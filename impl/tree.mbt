// IsoImage：对外入口。打开映像、按路径查目录、列目录。
//
// F1 的范围是「结构 + 目录树」：卷描述符、目录记录、路径解析、目录列举。
// 文件内容读取、Joliet、Rock Ridge、写入分别在后续功能里加。

///|
pub struct IsoImage {
  data : Bytes
  volume_id : String
  block_size : Int32
  volume_space_size : Int32
  root : DirectoryRecord
  /// Joliet 补充卷描述符的根目录；存在时默认使用它的名字（UCS-2）。
  joliet_root : DirectoryRecord?
  joliet_level : Int32
  /// 映像是否带 Rock Ridge 扩展（优先于 Joliet 使用它的名字与属性）。
  rock_ridge : Bool
  /// 路径表位置与长度：ECMA-119 9.4 的目录索引
  path_table_l_lba : Int32
  path_table_m_lba : Int32
  path_table_size : Int32
}

///|
/// 打开一个 ISO 9660 映像（内存中的完整字节流）。
pub fn IsoImage::open(data : Bytes) -> IsoImage raise IsoError {
  let descriptors = scan_volume_descriptors(data)
  let mut pvd_lba = -1
  for d in descriptors {
    if d.0 == 1 {
      pvd_lba = d.1
      break
    }
  }
  if pvd_lba < 0 {
    raise BadDescriptor(0)
  }
  let pvd = parse_primary_volume_descriptor(data, pvd_lba)
  // 声明容量必须落在实际数据范围内，避免后续按越界 extent 读取
  if pvd.root.extent < 0 {
    raise Truncated
  }
  // 全程 64 位：extent * 块大小在 32 位下会回绕，回绕后仍可能落在映像范围内，
  // 从而绕过这道「声明容量必须落在实际数据范围内」的检查
  let root_end = (pvd.root.extent.to_int64() + 1L) *
    pvd.logical_block_size.to_int64()
  if root_end > data.length().to_int64() {
    raise Truncated
  }
  let joliet = find_joliet_descriptor(data)
  let joliet_level = match joliet {
    Some(d) => d.level
    None => 0
  }
  let rock_ridge = detect_rock_ridge(data, pvd.logical_block_size, pvd.root)
  IsoImage::{
    data,
    volume_id: pvd.volume_id,
    block_size: pvd.logical_block_size,
    volume_space_size: pvd.volume_space_size,
    root: pvd.root,
    joliet_root: match joliet {
      Some(d) => Some(d.root)
      None => None
    },
    joliet_level,
    rock_ridge,
    path_table_l_lba: pvd.path_table_l_lba,
    path_table_m_lba: pvd.path_table_m_lba,
    path_table_size: pvd.path_table_size,
  }
}

///|
/// Rock Ridge 的 SP 条目只出现在根目录的「.」记录里，用它判断映像是否带 RR 扩展。
fn detect_rock_ridge(
  data : Bytes,
  block_size : Int32,
  root : DirectoryRecord,
) -> Bool raise IsoError {
  let reader = ByteReader::new(data)
  reader.seek(root.extent * block_size)
  let (first, _) = parse_directory_record_in(reader, false)
  let info = parse_rock_ridge(data, block_size, first.system_use)
  info.present
}

///|
pub fn IsoImage::volume_id(self : IsoImage) -> String {
  self.volume_id
}

///|
pub fn IsoImage::block_size(self : IsoImage) -> Int32 {
  self.block_size
}

///|
pub fn IsoImage::volume_space_size(self : IsoImage) -> Int32 {
  self.volume_space_size
}

///|
pub fn IsoImage::root(self : IsoImage) -> DirectoryRecord {
  self.root
}

///|
/// 是否使用 Joliet 名字（存在补充卷描述符时为真）。
pub fn IsoImage::uses_joliet(self : IsoImage) -> Bool {
  self.joliet_root is Some(_)
}

///|
/// El Torito 启动信息；映像不可启动时为 None。
pub fn IsoImage::boot_info(self : IsoImage) -> BootInfo? raise IsoError {
  match find_boot_catalog_lba(self.data) {
    Some(lba) => Some(parse_boot_catalog(self.data, lba))
    None => None
  }
}

///|
/// 映像是否带 Rock Ridge 扩展。
pub fn IsoImage::has_rock_ridge(self : IsoImage) -> Bool {
  self.rock_ridge
}

///|
/// Joliet 级别（1/2/3），无 Joliet 时为 0。
pub fn IsoImage::joliet_level(self : IsoImage) -> Int32 {
  self.joliet_level
}

///|
/// 当前生效的根目录：有 Joliet 用 Joliet 树，否则用主卷树。
fn IsoImage::active_root(self : IsoImage) -> DirectoryRecord {
  // Rock Ridge 的名字挂在主卷记录上，优先级高于 Joliet
  if self.rock_ridge {
    return self.root
  }
  match self.joliet_root {
    Some(root) => root
    None => self.root
  }
}

///|
/// 名字是否"忽略 ASCII 大小写地相等"。
/// 注意：这只是候选匹配，真正的寻址必须由 find_records 先做精确匹配，
/// 否则同目录下同时存在 lower.txt 与 LOWER.TXT 时会读到另一个文件的内容。
fn name_matches(a : String, b : String) -> Bool {
  a == b || ascii_eq_ignore_case(a, b)
}

///|
/// ASCII 大小写不敏感比较：ISO 9660 的文件名一律大写，但用户输入通常是混合大小写。
fn ascii_eq_ignore_case(a : String, b : String) -> Bool {
  if a.length() != b.length() {
    return false
  }
  let av = a.to_array()
  let bv = b.to_array()
  for i = 0; i < av.length(); i = i + 1 {
    let mut x = av[i].to_int()
    let mut y = bv[i].to_int()
    if x >= 97 && x <= 122 {
      x = x - 32
    }
    if y >= 97 && y <= 122 {
      y = y - 32
    }
    if x != y {
      return false
    }
  }
  true
}

///|
/// 读取一条目录记录所指向的目录数据，返回其中的全部记录（含 . 与 ..）。
fn IsoImage::read_directory(
  self : IsoImage,
  dir : DirectoryRecord,
) -> Array[DirectoryRecord] raise IsoError {
  self.read_directory_in(
    dir,
    self.uses_joliet() && !self.rock_ridge,
    self.rock_ridge,
  )
}

///|
/// 检查 SUSP 系统使用区能否被完整消费：每条条目的长度必须落在区内，
/// 遇到 0 长度后剩余字节必须全为零。长度被撑大的记录会把下一条目录
/// 记录吞进系统使用区，尾部会出现非零字节，这里据此拒绝。
fn susp_area_complete(area : Bytes) -> Bool {
  let mut i = 0
  while i < area.length() {
    if area.length() - i < 4 {
      return all_zero_from(area, i)
    }
    let len = area[i + 2].to_uint().reinterpret_as_int()
    if len < 4 || i + len > area.length() {
      return all_zero_from(area, i)
    }
    i = i + len
  }
  true
}

///|
fn all_zero_from(area : Bytes, start : Int32) -> Bool {
  for i = start; i < area.length(); i = i + 1 {
    if area[i].to_uint().reinterpret_as_int() != 0 {
      return false
    }
  }
  true
}

///|
/// 读取目录数据；`joliet` 为真时按 UCS-2 解码名字。
fn IsoImage::read_directory_in(
  self : IsoImage,
  dir : DirectoryRecord,
  joliet : Bool,
  rr : Bool,
) -> Array[DirectoryRecord] raise IsoError {
  if !dir.is_dir() {
    raise NotDirectory(dir.name)
  }
  let start = extent_offset(
    dir.extent,
    dir.size,
    self.block_size,
    self.data.length(),
  )
  let end = start + dir.size
  let reader = ByteReader::new(self.data)
  reader.seek(start)
  let out : Array[DirectoryRecord] = []
  while reader.position() < end {
    let record_start = reader.position()
    let sector_remaining = self.block_size - record_start % self.block_size
    let len_byte = reader.read_u8().reinterpret_as_int()
    reader.seek(record_start)
    if len_byte == 0 {
      // 填充：跳到下一个扇区边界
      let next = (reader.position() / self.block_size + 1) * self.block_size
      reader.seek(if next > end { end } else { next })
      continue
    }
    // 记录长度至少能容纳固定字段与文件标识符，且不能跨出本扇区。
    // 只靠 parse_directory_record_in 的 len<34 检查会放过 255 这类
    // 「长度本身在范围内、但把后续记录吞掉」的损坏。
    if len_byte < 34 || len_byte > sector_remaining {
      raise BadDescriptor(len_byte)
    }
    let file_id_len = self.data[record_start + 32]
      .to_uint()
      .reinterpret_as_int()
    let base_len = 33 + file_id_len + (if file_id_len % 2 == 0 { 1 } else { 0 })
    if len_byte < base_len {
      raise BadDescriptor(len_byte)
    }
    // `.` / `..` 在没有 Rock Ridge 时不应带系统使用区；开启 Rock Ridge 时
    // 由下面的 SUSP 完整性检查负责。
    if file_id_len == 1 {
      let name_byte = self.data[record_start + 33]
        .to_uint()
        .reinterpret_as_int()
      if name_byte == 0 || name_byte == 1 {
        if !rr && len_byte != base_len {
          raise BadDescriptor(len_byte)
        }
      }
    }
    if rr && len_byte > base_len {
      let area = sub_bytes(
        self.data,
        record_start + base_len,
        record_start + len_byte,
      )
      if !susp_area_complete(area) {
        raise BadDescriptor(len_byte)
      }
    }
    let (parsed, len) = parse_directory_record_in(reader, joliet)
    let record = parsed
    if len > 0 && rr {
      // Rock Ridge：替代名字、POSIX 属性、符号链接
      let info = parse_rock_ridge(self.data, self.block_size, record.system_use)
      match info.name {
        Some(alt) => record.name = alt
        None => ()
      }
      record.posix_mode = info.mode
      record.symlink_target = info.symlink
    }
    if len == 0 {
      // 填充：跳到下一个扇区边界
      let next = (reader.position() / self.block_size + 1) * self.block_size
      reader.seek(if next > end { end } else { next })
    } else {
      out.push(record)
    }
  }
  out
}

///|
/// 列出目录内容（默认过滤掉 . 与 ..），保持映像里的物理顺序。
pub fn IsoImage::list_dir(
  self : IsoImage,
  path : String,
) -> Array[DirectoryRecord] raise IsoError {
  let dir = self.find_record(path)
  let records = self.read_directory(dir)
  let out : Array[DirectoryRecord] = []
  let mut i = 0
  while i < records.length() {
    let r = records[i]
    if r.is_special() {
      i += 1
      continue
    }
    if r.is_multi_extent() {
      // 多段文件在列举时合并成一条，大小取各段之和
      let mut total = r.size
      let mut j = i + 1
      while j < records.length() {
        let next = records[j]
        total = total + next.size
        let more = next.is_multi_extent()
        j += 1
        if !more {
          break
        }
      }
      out.push(DirectoryRecord::{
        extent: r.extent,
        size: total,
        flags: r.flags & 0x7F,
        name: r.name,
        date: r.date,
        system_use: r.system_use,
        posix_mode: r.posix_mode,
        symlink_target: r.symlink_target,
      })
      i = j
    } else {
      out.push(r)
      i += 1
    }
  }
  out
}

///|
/// 按路径查找「组成同一实体的连续记录」。
///
/// ISO 9660 的多段文件（flags bit 7 = 1 表示后面还有一段）用同名连续记录描述，
/// 目录永远只有一条记录。
pub fn IsoImage::find_records(
  self : IsoImage,
  path : String,
) -> Array[DirectoryRecord] raise IsoError {
  let mut current = self.active_root()
  let segments : Array[String] = []
  for segment in path.split("/") {
    let seg = segment.to_owned()
    if seg != "" {
      segments.push(seg)
    }
  }
  if segments.length() == 0 {
    return [current]
  }
  for i = 0; i < segments.length(); i = i + 1 {
    let seg = segments[i]
    if !current.is_dir() {
      raise NotDirectory(current.name)
    }
    let records = self.read_directory(current)
    let matched : Array[DirectoryRecord] = []
    // 先做精确匹配：ISO 9660 名字大小写敏感，同目录允许 lower.txt 与 LOWER.TXT 并存。
    // 只有完全没有精确命中时，才退化为 ASCII 忽略大小写，避免读到另一个文件的内容。
    for r in records {
      if r.is_special() {
        continue
      }
      if r.name == seg {
        matched.push(r)
      }
    }
    if matched.length() == 0 {
      let mut started = false
      for r in records {
        if r.is_special() {
          continue
        }
        if name_matches(r.name, seg) {
          matched.push(r)
          started = true
        } else if started {
          break
        }
      }
    }
    if matched.length() == 0 {
      raise NotFound(path)
    }
    // 匹配到多条时要区分两种情况：
    //  - 同一文件的多段记录（名字相同且在目录里连续，属合法的多段文件）
    //  - 同名但彼此独立的成员（无法确定读哪一个）
    if matched.length() > 1 && i == segments.length() - 1 {
      let mut contiguous = true
      for k = 1; k < matched.length(); k = k + 1 {
        // 多段文件：除最后一段外都带多段标志
        if !matched[k - 1].is_multi_extent() {
          contiguous = false
          break
        }
      }
      if !contiguous {
        raise AmbiguousPath(path)
      }
    }
    let is_last = i == segments.length() - 1
    if is_last {
      return matched
    }
    if matched.length() > 1 {
      raise NotDirectory(seg)
    }
    current = matched[0]
  }
  [current]
}

///|
/// 按路径查找一条记录（多段文件返回第一段）。
pub fn IsoImage::find_record(
  self : IsoImage,
  path : String,
) -> DirectoryRecord raise IsoError {
  self.find_records(path)[0]
}

///|
/// 读取文件内容：多段文件按记录顺序拼接，目录以 IsDirectory 失败。
/// 全程做边界检查，越界一律 Truncated，不会读到映像之外。
pub fn IsoImage::read_file(
  self : IsoImage,
  path : String,
) -> Bytes raise IsoError {
  let records = self.find_records(path)
  if records[0].is_dir() {
    raise IsDirectory(path)
  }
  if records[0].is_symlink() {
    raise IsSymlink(path)
  }
  // 先按 64 位累加并逐段校验边界，再分配：否则畸形映像可让一条记录声明 2 GiB，
  // 在人工检查前就触发一次巨型分配。
  let mut total64 : Int64 = 0
  for r in records {
    if r.size < 0 {
      raise Truncated
    }
    total64 = total64 + r.size.to_int64()
  }
  if total64 > self.data.length().to_int64() {
    raise Truncated
  }
  let total = total64.to_int()
  let out = FixedArray::make(total, b'\x00')
  let mut written = 0
  for r in records {
    let start = extent_offset(
      r.extent,
      r.size,
      self.block_size,
      self.data.length(),
    )
    for i = 0; i < r.size; i = i + 1 {
      out[written + i] = self.data[start + i]
    }
    written = written + r.size
  }
  Bytes::from_array(out[:])
}

///|
/// 区间读取：取文件 [offset, offset+length) 的一段，length 为 0 表示读到结尾。
/// 相比 read_file，大文件不必整块二次拷贝；越界与目录/符号链接同样报错。
pub fn IsoImage::read_range(
  self : IsoImage,
  path : String,
  offset : Int32,
  length : Int32,
) -> Bytes raise IsoError {
  let records = self.find_records(path)
  if records[0].is_dir() {
    raise IsDirectory(path)
  }
  if records[0].is_symlink() {
    raise IsSymlink(path)
  }
  // 先按 64 位算总长，避免 32 位回绕
  let mut total64 : Int64 = 0
  for r in records {
    if r.size < 0 {
      raise Truncated
    }
    total64 = total64 + r.size.to_int64()
  }
  if total64 > self.data.length().to_int64() {
    raise Truncated
  }
  let total = total64.to_int()
  if offset < 0 || offset > total || length < 0 {
    raise Truncated
  }
  let want = if length == 0 { total - offset } else { length }
  // 全程 64 位：offset + want 在 32 位下会回绕为负，回绕后判据恒假，
  // 随后按 want 申请巨型缓冲区；这里必须用 Int64 比较
  if offset.to_int64() + want.to_int64() > total64 {
    raise Truncated
  }
  let out = FixedArray::make(want, b'\x00')
  // 用 64 位游标定位区间在「拼接后的文件」里的绝对位置，跨段拷贝
  let mut seg_start : Int64 = 0
  let mut written = 0
  let offset64 = offset.to_int64()
  let want64 = want.to_int64()
  for r in records {
    let seg_end = seg_start + r.size.to_int64()
    let from64 = if offset64 > seg_start { offset64 } else { seg_start }
    let to64 = if offset64 + want64 < seg_end {
      offset64 + want64
    } else {
      seg_end
    }
    if from64 < to64 {
      let start = extent_offset(
        r.extent,
        r.size,
        self.block_size,
        self.data.length(),
      )
      let mut i = (from64 - seg_start).to_int()
      let n = (to64 - from64).to_int()
      for _j = 0; _j < n; _j = _j + 1 {
        out[written] = self.data[start + i]
        written = written + 1
        i = i + 1
      }
    }
    seg_start = seg_end
  }
  Bytes::from_array(out[:])
}

///|
/// 遍历结果的一项。
pub struct WalkEntry {
  path : String
  is_dir : Bool
  is_symlink : Bool
  size : Int32
}

///|
/// 这条解压路径能否安全地拼到目标目录下。
///
/// 映像来自外部，目录名可能包含 `..` / `.` / 反斜杠或盘符分隔符：
/// 直接与输出目录拼接会写到目标目录之外（zip-slip 类问题）。
pub fn WalkEntry::is_safe_extract_path(self : WalkEntry) -> Bool {
  for segment in self.path.split("/") {
    let seg = segment.to_owned()
    if seg == ".." || seg == "." {
      return false
    }
    // 全角点 U+FF0E / 全角斜杠 U+FF0F：某些宿主做 NFD 归一化后会变成 . 与 /，
    // 与 .. 同义，必须一并拒绝
    if seg.contains("\u{FF0E}") || seg.contains("\u{FF0F}") {
      return false
    }
    // NUL 不能出现在文件名里：某些宿主会截断路径，让后续字节被当成新路径
    if seg.contains("\u{0}") {
      return false
    }
    // Windows 会把 \\ 与 : 当作路径分隔 / 盘符，跨平台解压时必须一并拒绝
    if seg.contains("\\") || seg.contains(":") {
      return false
    }
  }
  true
}

///|
/// 递归遍历目录树（路径形如 /Docs/note.md，按物理顺序）。
pub fn IsoImage::walk(
  self : IsoImage,
  path : String,
) -> Array[WalkEntry] raise IsoError {
  let out : Array[WalkEntry] = []
  self.walk_into(path, "", out, 0)
  out
}

///|
fn IsoImage::walk_into(
  self : IsoImage,
  path : String,
  prefix : String,
  out : Array[WalkEntry],
  depth : Int32,
) -> Unit raise IsoError {
  // 目录图是"记录 → 块"的任意引用，畸形映像能让某条子目录记录指回祖先，
  // 递归会无限下去。ECMA-119 的层级上限是 8，这里给宽松的 64 层再报损坏。
  if depth > 64 {
    raise BadDescriptor(0)
  }
  for entry in self.list_dir(path) {
    let child = prefix + "/" + entry.name
    out.push(WalkEntry::{
      path: child,
      is_dir: entry.is_dir(),
      is_symlink: entry.is_symlink(),
      size: entry.size,
    })
    if entry.is_dir() {
      self.walk_into(child, child, out, depth + 1)
    }
  }
}

///|
/// 结构校验结果。
pub struct ValidationReport {
  directories : Int32
  files : Int32
  symlinks : Int32
  total_bytes : Int32
  problems : Array[String]
}

///|

///|
/// 读取路径表（ECMA-119 9.4）：优先 L 表（小端），L 表缺失时退回 M 表（大端）。
/// 记录按层序排列，parent_index 是父目录在表内的序号（1 起），根目录为 1。

///|
/// 按给定表位置与字节序解析路径表（L 表小端，M 表大端）。
fn IsoImage::path_table_at(
  self : IsoImage,
  lba : Int32,
  big_endian : Bool,
) -> Array[PathTableEntry] raise IsoError {
  let start = extent_offset(
    lba,
    self.path_table_size,
    self.block_size,
    self.data.length(),
  )
  let end = start + self.path_table_size
  let levels : Array[Int32] = []
  let out : Array[PathTableEntry] = []
  let mut at = start
  let mut number : Int32 = 1
  while at + 8 <= end {
    let len_di = self.data[at].to_uint().reinterpret_as_int()
    if len_di == 0 {
      break
    }
    let pad = if len_di % 2 == 1 { 1 } else { 0 }
    if at + 8 + len_di + pad > end {
      raise BadDescriptor(len_di)
    }
    let extent = path_table_u32(self.data, at + 2, big_endian)
    let parent = path_table_u16(self.data, at + 6, big_endian)
    let name = ascii_of(sub_bytes(self.data, at + 8, at + 8 + len_di))
    let level = if number == 1 {
      1
    } else if parent >= 1 && parent < number {
      levels[parent - 1] + 1
    } else {
      1
    }
    levels.push(level)
    out.push(PathTableEntry::{ name, extent, parent_index: parent, level, })
    at = at + 8 + len_di + pad
    number = number + 1
  }
  out
}

///|
/// 读取路径表（ECMA-119 9.4）：优先 L 表（小端），L 表缺失时退回 M 表（大端）。
pub fn IsoImage::path_table(
  self : IsoImage,
) -> Array[PathTableEntry] raise IsoError {
  if self.path_table_l_lba > 0 {
    return self.path_table_at(self.path_table_l_lba, false)
  }
  if self.path_table_m_lba > 0 {
    return self.path_table_at(self.path_table_m_lba, true)
  }
  raise BadDescriptor(140)
}

///|
/// 检查目录声明区内的记录是否自洽：记录不能跨扇区，实际记录所需的空间
/// 不能超过目录记录声明的 data length，声明区尾部必须是全零填充。
fn IsoImage::directory_layout_problem(
  self : IsoImage,
  dir : DirectoryRecord,
) -> String? raise IsoError {
  if dir.size <= 0 || dir.size % self.block_size != 0 {
    return Some(
      "目录声明大小不是逻辑块大小的整数倍: " + dir.name,
    )
  }
  let start = extent_offset(
    dir.extent,
    dir.size,
    self.block_size,
    self.data.length(),
  )
  let end = start + dir.size
  let reader = ByteReader::new(self.data)
  reader.seek(start)
  let mut pos = start
  let mut consumed = start
  while pos < end {
    reader.seek(pos)
    let sector_remaining = self.block_size - pos % self.block_size
    let len = self.data[pos].to_uint().reinterpret_as_int()
    if len == 0 {
      let sector_end = pos + sector_remaining
      for i = pos; i < sector_end; i = i + 1 {
        if self.data[i].to_uint().reinterpret_as_int() != 0 {
          return Some("目录声明区尾部存在非零数据: " + dir.name)
        }
      }
      let next = (pos / self.block_size + 1) * self.block_size
      pos = if next > end { end } else { next }
      continue
    }
    if len < 34 || len > sector_remaining {
      return Some(
        "目录记录长度非法（\{len}，本扇区剩余 \{sector_remaining}）: " +
        dir.name,
      )
    }
    if pos + len > end {
      return Some("目录声明大小小于实际记录所需: " + dir.name)
    }
    let (_, parsed_len) = parse_directory_record_in(reader, false)
    if parsed_len != len {
      return Some(
        "目录记录长度字段与解析结果不一致: " + dir.name,
      )
    }
    pos = pos + len
    consumed = pos
  }
  let needed = ceil_sectors(consumed - start, self.block_size) * self.block_size
  if needed > dir.size {
    return Some(
      "目录声明大小小于实际记录所需（需要 \{needed} 字节，声明 \{dir.size}）: " +
      dir.name,
    )
  }
  // 记录结束后到声明区末尾之间只允许零填充
  for i = consumed; i < end; i = i + 1 {
    if self.data[i].to_uint().reinterpret_as_int() != 0 {
      return Some("目录声明区尾部存在非零数据: " + dir.name)
    }
  }
  None
}

///|
/// 统计目录中的非特殊条目数量（不跟随子目录）。
fn IsoImage::count_dir_entries(
  self : IsoImage,
  dir : DirectoryRecord,
  joliet : Bool,
  rr : Bool,
) -> Int32 raise IsoError {
  let entries = self.read_directory_in(dir, joliet, rr)
  let mut count = 0
  for entry in entries {
    if !entry.is_special() {
      count = count + 1
    }
  }
  count
}

///|
pub fn IsoImage::validate(self : IsoImage) -> ValidationReport {
  let problems : Array[String] = []
  let mut directories = 0
  let mut files = 0
  let mut symlinks = 0
  let mut total_bytes = 0
  let stack : Array[String] = ["/"]
  while stack.length() > 0 {
    let dir = stack.pop().unwrap()
    directories = directories + 1
    let entries = self.list_dir(dir) catch {
      // 日期非法单独记账，避免被"无法列出目录"这类笼统文案吞掉。
      BadDate(field) => {
        problems.push("日期字段越界（" + field + "）: " + dir)
        continue
      }
      _ => {
        problems.push("无法列出目录: " + dir)
        continue
      }
    }
    // ECMA-119 9.1：每个目录的前两条记录必须是「本目录」与「父目录」。
    // 目录记录长度字段被篡改时会吞掉后续记录，只靠 list_dir 看不出来（会得到空目录），
    // 这条结构断言能把那种损坏拦下来。
    let raw = self.read_directory(self.find_record(dir)) catch {
      BadDate(field) => {
        problems.push("日期字段越界（" + field + "）: " + dir)
        continue
      }
      _ => {
        problems.push("目录记录无法读取: " + dir)
        continue
      }
    }
    let layout = self.directory_layout_problem(self.find_record(dir)) catch {
      BadDate(field) => Some("日期字段越界（" + field + "）: " + dir)
      _ => Some("目录布局无法读取: " + dir)
    }
    match layout {
      Some(msg) => problems.push(msg)
      None => ()
    }
    let dot_ok = raw.length() >= 2 &&
      raw[0].name == "\u{0}" &&
      raw[1].name == "\u{1}"
    if !dot_ok {
      problems.push("目录缺少 . / .. 前导记录: " + dir)
    } else {
      // 前导记录存在还不够：按 ECMA-119 9.1，. 必须指向本目录、.. 必须指向父目录。
      // 只查存在性会放过「记录被整体搬移/指向错误块」的损坏。
      let self_rec = Some(self.find_record(dir)) catch { _ => None }
      match self_rec {
        Some(me) => {
          if raw[0].extent != me.extent {
            problems.push("目录的 . 记录 extent 与自身不符: " + dir)
          }
          let parent_rec = Some(self.find_record(parent_of(dir))) catch {
            _ => None
          }
          match parent_rec {
            Some(parent) =>
              if raw[1].extent != parent.extent {
                problems.push(
                  "目录的 .. 记录 extent 与父目录不符: " + dir,
                )
              }
            None => ()
          }
        }
        None => problems.push("目录自身记录无法解析: " + dir)
      }
    }
    for entry in entries {
      let child = if dir == "/" {
        "/" + entry.name
      } else {
        dir + "/" + entry.name
      }
      // 目录记录的日期字段来自外部映像：月份 0/13、日 32 这类值都能被解析出来，
      // 但 ls 会渲染成 2026-13-02T03:04:05。记录本身合法不代表时间可用，单独查。
      let d = entry.date
      if d.month < 1 || d.month > 12 {
        problems.push("日期月份越界（\{d.month}）: " + child)
      }
      if d.day < 1 || d.day > 31 {
        problems.push("日期日越界（\{d.day}）: " + child)
      }
      if d.hour > 23 || d.minute > 59 || d.second > 59 {
        problems.push("日期时分秒越界: " + child)
      }
      if entry.is_dir() {
        stack.push(child)
      } else if entry.is_symlink() {
        // 符号链接没有自身内容，只计数
        symlinks = symlinks + 1
      } else {
        files = files + 1
        total_bytes = total_bytes + entry.size
        let bytes = Some(self.read_file(child)) catch { _ => None }
        match bytes {
          Some(data) =>
            if data.length() != entry.size {
              problems.push("读取长度不符: " + child)
            }
          None => problems.push("读取失败: " + child)
        }
      }
    }
  }
  // 路径表交叉校验：它是目录树的扁平索引，必须与目录记录自洽（ECMA-119 9.4）
  // ECMA-119 9.4：类型 1 卷描述符里 L 路径表是必需字段。LBA 为 0 表示这张映像
  // 没有路径表 —— 那是非法结构，不能静默跳过校验（否则 verify 会对残缺映像报 OK）。
  if self.path_table_l_lba <= 0 {
    problems.push(
      "主卷描述符缺少 L 路径表（LBA 为 0，ECMA-119 9.4 要求必须有）",
    )
  }
  // LBA 有值但大小为 0 同样不完整：它会让后面两段校验都因 `size > 0` 而跳过。
  if self.path_table_l_lba > 0 && self.path_table_size <= 0 {
    problems.push(
      "主卷描述符的路径表大小为 0（ECMA-119 9.4 要求非零）",
    )
  }
  if self.path_table_l_lba > 0 && self.path_table_size > 0 {
    let table : Array[PathTableEntry] = self.path_table() catch {
      _ => {
        let empty : Array[PathTableEntry] = []
        empty
      }
    }
    if table.length() == 0 {
      problems.push("路径表无法解析或为空")
    } else {
      if table[0].extent != self.root.extent {
        problems.push("路径表根目录 extent 与主卷描述符不一致")
      }
      let mut number : Int32 = 1
      for entry in table {
        // ECMA-119 9.4 的层级上限以根目录为第 1 级、最多 8 级子目录（最深 9）；
        // builder 允许 8 级子目录，故这里按 ≤ 9 判定，两侧口径必须一致。
        if entry.level < 1 || entry.level > 9 {
          problems.push("路径表目录层级越界: " + entry.name)
        }
        if number > 1 &&
          (entry.parent_index < 1 || entry.parent_index >= number) {
          problems.push("路径表父目录序号非法: " + entry.name)
        }
        let ok = try {
          let offset = extent_offset(
            entry.extent,
            1,
            self.block_size,
            self.data.length(),
          )
          let reader = ByteReader::new(self.data)
          reader.seek(offset)
          let parsed = parse_directory_record(reader)
          parsed.0.is_dir()
        } catch {
          _ => false
        }
        if !ok {
          problems.push("路径表条目不指向目录: " + entry.name)
        }
        number = number + 1
      }
    }
  }
  // M 路径表在 ECMA-119 里是可选的（L 必需），但本库 README 声明支持 L/M
  // 交叉校验；M 缺失时如果静默跳过，那张声明就不成立。这里报出来。
  if self.path_table_l_lba > 0 && self.path_table_m_lba <= 0 {
    problems.push(
      "主卷描述符缺少 M 路径表（LBA 为 0，无法做 L/M 交叉校验）",
    )
  }
  // L / M 两份路径表只字节序不同，内容必须一致（ECMA-119 9.4）
  if self.path_table_l_lba > 0 &&
    self.path_table_m_lba > 0 &&
    self.path_table_size > 0 {
    let l_table : Array[PathTableEntry] = self.path_table_at(
      self.path_table_l_lba,
      false,
    ) catch {
      _ => {
        let empty : Array[PathTableEntry] = []
        empty
      }
    }
    let m_table : Array[PathTableEntry] = self.path_table_at(
      self.path_table_m_lba,
      true,
    ) catch {
      _ => {
        let empty : Array[PathTableEntry] = []
        empty
      }
    }
    if l_table.length() != m_table.length() {
      problems.push("L / M 路径表条目数不一致")
    } else {
      for k = 0; k < l_table.length(); k = k + 1 {
        if l_table[k].extent != m_table[k].extent ||
          l_table[k].parent_index != m_table[k].parent_index ||
          l_table[k].name != m_table[k].name {
          problems.push("L / M 路径表内容不一致: " + l_table[k].name)
          break
        }
      }
    }
  }
  // El Torito：只在映像确实带启动目录时校验；没有启动记录本身不是问题。
  // 除了「能不能解析」，还要查语义合法性：启动目录来自外部映像，
  // 解析成功不代表内容可用（LBA 可以指到映像之外、扇区数可以是 0）。
  let boot_lba = find_boot_catalog_lba(self.data) catch { _ => None }
  match boot_lba {
    Some(lba) => {
      let parsed = Some(parse_boot_catalog(self.data, lba)) catch { _ => None }
      match parsed {
        Some(info) => {
          let blocks = self.data.length() / self.block_size
          // 值域检查：El Torito 2.0 规定 media_type 只有 0..4 五种，
          // platform_id 只有 0/1/2/0xEF 四种。外部映像可以填任意字节，
          // 解析成功不代表驱动能认。
          let check_domain = fn(
            kind : String,
            mtype : Int32,
            pid : Int32,
          ) -> Unit {
            if mtype < 0 || mtype > 4 {
              problems.push(
                "El Torito \{kind} media_type=\{mtype} 不是 0..4 的合法值",
              )
            }
            if pid != 0 && pid != 1 && pid != 2 && pid != 0xEF {
              problems.push(
                "El Torito \{kind} platform_id=\{pid} 不是 0/1/2/0xEF 之一",
              )
            }
          }
          check_domain("默认启动项", info.media_type, info.platform_id)
          // 默认启动项
          if info.sector_count <= 0 {
            problems.push(
              "El Torito 默认启动项扇区数为 \{info.sector_count}（应为正）",
            )
          }
          if info.load_lba < 0 || info.load_lba >= blocks {
            problems.push(
              "El Torito 默认启动项 load_lba=\{info.load_lba} 超出映像范围（共 \{blocks} 块）",
            )
          }
          // 附加启动项（UEFI 等）。entries[0] 就是上面的默认启动项，
          // 从 1 开始遍历，否则同一个条目会被报告两次。
          for k = 1; k < info.entries.length(); k = k + 1 {
            let entry = info.entries[k]
            if entry.sector_count <= 0 {
              problems.push(
                "El Torito 附加启动项扇区数为 \{entry.sector_count}（应为正）",
              )
            }
            if entry.load_lba < 0 || entry.load_lba >= blocks {
              problems.push(
                "El Torito 附加启动项 load_lba=\{entry.load_lba} 超出映像范围（共 \{blocks} 块）",
              )
            }
            check_domain("附加启动项", entry.media_type, entry.platform_id)
          }
        }
        None => problems.push("El Torito 启动目录校验失败")
      }
    }
    None => ()
  }
  // 主卷与 Joliet 卷描述同一棵树；根目录条目数不一致通常意味着其中一份
  // 目录数据被截断（例如写侧把 Rock Ridge 记录溢出到相邻 Joliet 区）。
  if self.uses_joliet() {
    let iso_count = self.count_dir_entries(self.root, false, self.rock_ridge) catch {
      _ => -1
    }
    let joliet_count = match self.joliet_root {
      Some(root) => self.count_dir_entries(root, true, false) catch { _ => -1 }
      None => -1
    }
    if iso_count >= 0 && joliet_count >= 0 && iso_count != joliet_count {
      problems.push(
        "主卷与 Joliet 卷的根目录条目数不一致（\{iso_count} vs \{joliet_count}）",
      )
    }
  }
  ValidationReport::{ directories, files, symlinks, total_bytes, problems, }
}

///|
/// 文件大小（多段文件为各段之和）。
pub fn IsoImage::file_size(
  self : IsoImage,
  path : String,
) -> Int32 raise IsoError {
  let mut total : Int64 = 0
  for r in self.find_records(path) {
    if r.size < 0 {
      raise Truncated
    }
    total = total + r.size.to_int64()
  }
  if total > 2147483647L {
    raise Truncated
  }
  total.to_int()
}
