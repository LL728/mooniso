// mooniso 命令行：info（卷信息）与 ls（列目录）。
//
// 输出是稳定的纯文本，便于与系统挂载结果做逐行对拍。

///|
/// 一个子命令的元数据。用法文本由这张表渲染，不再各写一份。
struct Subcommand {
  name : String
  argv : String
  summary : String
}

///|
fn subcommands() -> Array[Subcommand] {
  let out : Array[Subcommand] = [
    {
      name: "info",
      argv: "<image.iso>",
      summary: "卷信息与 El Torito 启动信息",
    },
    {
      name: "ls",
      argv: "<image.iso> [path]",
      summary: "列一级目录（默认 /）",
    },
    { name: "tree", argv: "<image.iso> [path]", summary: "递归列出子树", },
    {
      name: "cat",
      argv: "<image.iso> <path>",
      summary: "输出文件内容（UTF-8 解码）",
    },
    {
      name: "extract",
      argv: "<image.iso> <path> <out>",
      summary: "落盘单个文件（二进制安全）",
    },
    {
      name: "extract-all",
      argv: "<image.iso> <dir>",
      summary: "整树导出，跳过符号链接",
    },
    {
      name: "verify",
      argv: "<image.iso>",
      summary: "结构体检：计数与问题清单",
    },
    {
      name: "udf-ls",
      argv: "<image.iso> [path]",
      summary: "走 UDF 视角列目录",
    },
    {
      name: "udf-cat",
      argv: "<image.iso> <path>",
      summary: "走 UDF 视角读文件",
    },
    {
      name: "create",
      argv: "<out.iso> <dir> [--boot p] [--efi p] [--link p=t] [--level 1|2|3] [--rr 109|112] [--no-rr] [--boot-info-table]",
      summary: "从目录生成映像",
    },
  ]
  out
}

///|
fn find_subcommand(name : String) -> Subcommand? {
  for spec in subcommands() {
    if spec.name == name {
      return Some(spec)
    }
  }
  None
}

///|
/// 每个子命令至少需要几个位置参数（表格之外还要单独声明，因为 argv 是给人看的字符串）。
fn min_args(name : String) -> Int32 {
  match name {
    "info" | "verify" | "ls" | "tree" | "udf-ls" => 1
    "cat" | "udf-cat" | "extract-all" | "create" => 2
    "extract" => 3
    _ => 0
  }
}

///|
fn usage() -> Unit {
  println("usage: mooniso <subcommand> [args...]")
  for spec in subcommands() {
    println("  \{spec.name} \{spec.argv}\n        \{spec.summary}")
  }
  println("")
  println("退出码：0 成功，1 映像或 I/O 错误，2 用法错误")
}

///|
fn print_info(image : @mooniso.IsoImage) -> Unit raise @mooniso.IsoError {
  let root = image.root()
  println("volume_id=\{image.volume_id()}")
  println("block_size=\{image.block_size()}")
  println("volume_space_size=\{image.volume_space_size()}")
  println("root_extent=\{root.extent}")
  println("root_size=\{root.size}")
  print_boot(image)
}

///|
/// 打印 El Torito 启动信息（不可启动的映像什么都不打印）。
fn print_boot(image : @mooniso.IsoImage) -> Unit raise @mooniso.IsoError {
  match image.boot_info() {
    Some(info) => {
      println("bootable=\{info.bootable}")
      println("boot_platform=\{info.platform_id}")
      println("boot_media=\{info.media_type}")
      println("boot_sectors=\{info.sector_count}")
      println("boot_load_lba=\{info.load_lba}")
      for i = 1; i < info.entries.length(); i = i + 1 {
        let entry = info.entries[i]
        println(
          "boot_entry_\{i}=platform=\{entry.platform_id},sectors=\{entry.sector_count},load_lba=\{entry.load_lba}",
        )
      }
    }
    None => ()
  }
}

///|
fn print_listing(
  image : @mooniso.IsoImage,
  path : String,
) -> Unit raise @mooniso.IsoError {
  for entry in image.list_dir(path) {
    let kind = if entry.is_dir() {
      "dir"
    } else if entry.is_symlink() {
      "link"
    } else {
      "file"
    }
    let suffix = match entry.symlink_target {
      Some(target) => "\t-> \{target}"
      None => ""
    }
    println(
      "\{entry.name}\t\{kind}\t\{entry.size}\t\{entry.date.to_iso_string()}" +
      suffix,
    )
  }
}

///|
fn fs_create_dir(path : String) -> Unit raise @mooniso.IsoError {
  if @fs.path_exists(path) {
    return
  }
  @fs.create_dir(path) catch {
    @fs.IOError::IOError(msg) => raise @mooniso.IsoError::HostIoError(msg)
  }
}

///|

///|
/// 把宿主 I/O 错误转换成库的错误类型，避免调用方同时处理两套错误。
fn fs_read_dir(path : String) -> ArrayView[String] raise @mooniso.IsoError {
  @fs.read_dir(path) catch {
    @fs.IOError::IOError(msg) => raise @mooniso.IsoError::HostIoError(msg)
  }
}

///|
fn fs_is_dir(path : String) -> Bool raise @mooniso.IsoError {
  @fs.is_dir(path) catch {
    @fs.IOError::IOError(msg) => raise @mooniso.IsoError::HostIoError(msg)
  }
}

///|
fn fs_read_bytes(path : String) -> Bytes raise @mooniso.IsoError {
  @fs.read_file_to_bytes(path) catch {
    @fs.IOError::IOError(msg) => raise @mooniso.IsoError::HostIoError(msg)
  }
}

///|
fn fs_write_bytes(path : String, data : Bytes) -> Unit raise @mooniso.IsoError {
  @fs.write_bytes_to_file(path, data) catch {
    @fs.IOError::IOError(msg) => raise @mooniso.IsoError::HostIoError(msg)
  }
}

///|
/// 取路径最后一段（同时兼容 / 与 \\ 分隔符）。
fn base_name(path : String) -> String {
  let chars = path.to_array()
  let mut last = -1
  for i = 0; i < chars.length(); i = i + 1 {
    let code = chars[i].to_int()
    if code == 47 || code == 92 {
      last = i
    }
  }
  path[last + 1:].to_owned()
}

///|
/// 递归把本地目录加进映像。
fn pack_dir(
  builder : @mooniso.IsoBuilder,
  fs_dir : String,
  iso_dir : String,
) -> Unit raise @mooniso.IsoError {
  for entry in fs_read_dir(fs_dir) {
    // read_dir 只给出条目名，需要自己拼回完整路径
    let name = base_name(entry)
    let child_fs = if fs_dir.has_suffix("/") {
      fs_dir + name
    } else {
      fs_dir + "/" + name
    }
    let iso_path = if iso_dir == "/" {
      "/" + name
    } else {
      iso_dir + "/" + name
    }
    if fs_is_dir(child_fs) {
      builder.add_directory(iso_path)
      pack_dir(builder, child_fs, iso_path)
    } else {
      builder.add_file(iso_path, fs_read_bytes(child_fs))
    }
  }
}

///|
fn print_udf_listing(
  image : @mooniso.UdfImage,
  path : String,
) -> Unit raise @mooniso.IsoError {
  for entry in image.list_dir(path) {
    // UdfEntry 没有符号链接字段：UDF 1.02 的符号链接经 FID 的 ICB 表达，本版本不解出
    let kind = if entry.is_dir { "dir" } else { "file" }
    println("\{entry.name}\t\{kind}\t\{entry.size}")
  }
}

///|
fn print_tree(
  image : @mooniso.IsoImage,
  path : String,
) -> Unit raise @mooniso.IsoError {
  for entry in image.walk(path) {
    let kind = if entry.is_dir {
      "dir"
    } else if entry.is_symlink {
      "link"
    } else {
      "file"
    }
    println("\{entry.path}\t\{kind}\t\{entry.size}")
  }
}

///|
fn extract_all(
  image : @mooniso.IsoImage,
  path : String,
  out_dir : String,
) -> Unit raise @mooniso.IsoError {
  fs_create_dir(out_dir)
  let mut count = 0
  let mut skipped_links = 0
  let mut skipped_unsafe = 0
  let mut failed = 0
  for entry in image.walk(path) {
    // 映像来自外部：含 .. / . / 反斜杠 / 盘符的路径拼到 out_dir 下会逃出目标目录，
    // 一律跳过并计数，不落盘。
    if !entry.is_safe_extract_path() {
      skipped_unsafe = skipped_unsafe + 1
      continue
    }
    let target = out_dir + entry.path
    if entry.is_dir {
      // 目录建不出来（例如名字在宿主上非法）也不能让整棵导出作废
      let ok = try {
        fs_create_dir(target)
        true
      } catch {
        _ => false
      }
      if !ok {
        failed = failed + 1
      }
    } else if entry.is_symlink {
      // 符号链接不落地（目标可能指向映像外），只统计
      skipped_links = skipped_links + 1
    } else {
      // 单个文件写失败（例如文件名含宿主非法字符）只跳过这一个，
      // 其余成员照常导出；否则用户拿到的是不完整的目录树却只看到一行错误。
      let ok = try {
        fs_write_bytes(target, image.read_file(entry.path))
        true
      } catch {
        _ => false
      }
      if ok {
        count = count + 1
      } else {
        failed = failed + 1
      }
    }
  }
  println(
    "extracted \{count} files to \{out_dir} (skipped \{skipped_links} symlinks, \{skipped_unsafe} unsafe paths, \{failed} failed)",
  )
}

///|

///|
/// 块 256 是否有合法的 UDF Anchor（tag id=2、校验和正确）。
/// 用它区分「不是 UDF 映像」与「是 UDF 但结构损坏」。
fn looks_like_udf(data : Bytes) -> Bool {
  // 三个 Anchor 位置都要看：块 256、N-256、N-1（ECMA-167 备份惯例）。
  // 只看块 256 会把「主 Anchor 损坏、备份完好」的 UDF 映像误判成「不是 UDF」，
  // 于是 verify 静默跳过 UDF 体检。
  let blocks = data.length() / 2048
  let candidates : Array[Int32] = [256, blocks - 256, blocks - 1]
  for blk in candidates {
    if blk < 0 || blk >= blocks {
      continue
    }
    let at = blk * 2048
    if at + 16 > data.length() {
      continue
    }
    let id = data[at].to_uint().reinterpret_as_int() |
      (data[at + 1].to_uint().reinterpret_as_int() << 8)
    if id != 2 {
      continue
    }
    let mut sum = 0
    for i = 0; i < 16; i = i + 1 {
      if i != 4 {
        sum = sum + data[at + i].to_uint().reinterpret_as_int()
      }
    }
    if sum % 256 == data[at + 4].to_uint().reinterpret_as_int() {
      return true
    }
  }
  false
}

///|
fn verify_image(image : @mooniso.IsoImage) -> Int32 {
  let report = image.validate()
  println("directories=\{report.directories}")
  println("files=\{report.files}")
  println("symlinks=\{report.symlinks}")
  println("bytes=\{report.total_bytes}")
  println("joliet=\{image.uses_joliet()}")
  println("rock_ridge=\{image.has_rock_ridge()}")
  for problem in report.problems {
    println("PROBLEM\t\{problem}")
  }
  report.problems.length()
}

///|
fn create_image(
  out_path : String,
  src_dir : String,
  boot_path : String?,
  efi_path : String?,
  links : Array[String],
  name_level : Int32,
  rr_version : Int32,
  boot_info_table : Bool,
  enable_rr : Bool,
) -> Unit raise @mooniso.IsoError {
  let builder = @mooniso.IsoBuilder::new()
  builder.volume_id("MOONISO")
  builder.name_level(name_level)
  builder.rr_version(rr_version)
  // Rock Ridge 的 NM 保存原文件名：长名字会撑爆 255 字节的目录记录，
  // 关掉它可以让超长名按 ISO 层截断处理（名字信息会丢，但映像能生成）。
  builder.rock_ridge(enable_rr)
  if boot_info_table {
    builder.boot_info_table(true)
    println("boot info table: on")
  }
  pack_dir(builder, src_dir, "/")
  match boot_path {
    Some(path) => {
      builder.boot_image(path, 4, 0)
      println("boot image: \{path}")
    }
    None => ()
  }
  match efi_path {
    Some(path) => {
      builder.boot_image_efi(path, 4)
      println("efi image: \{path}")
    }
    None => ()
  }
  for link in links {
    // 形式：/path=target
    let mut at = -1
    let chars = link.to_array()
    for i = 0; i < chars.length(); i = i + 1 {
      if chars[i].to_int() == 61 {
        at = i
        break
      }
    }
    if at > 0 {
      builder.add_symlink(link[:at].to_owned(), link[at + 1:].to_owned())
    }
  }
  fs_write_bytes(out_path, builder.build())
  println("created \{out_path} from \{src_dir}")
}

///|

///|
/// 返回进程退出码：0 成功，1 运行/结构错误，2 用法错误。
fn run_cli(args : Array[String]) -> Int32 {
  // 各后端 argv 形状不同：wasm-gc/native 是 [程序, ...]，js 是 [node, 脚本.js, ...]
  let mut base = 1
  if base < args.length() && args[base].has_suffix(".js") {
    base += 1
  }
  if base >= args.length() {
    usage()
    return 2
  }
  let command = args[base]
  if command == "--help" || command == "-h" || command == "help" {
    usage()
    return 0
  }
  try {
    if command == "create" {
      if base + 2 >= args.length() {
        usage()
        return 2
      }
      let mut boot : String? = None
      let mut efi : String? = None
      let mut name_level = 1
      let mut rr_version = 109
      let mut boot_info_table = false
      let mut enable_rr = true
      let links : Array[String] = []
      for i = base + 3; i < args.length(); i = i + 1 {
        if args[i] == "--boot" && i + 1 < args.length() {
          boot = Some(args[i + 1])
        }
        if args[i] == "--efi" && i + 1 < args.length() {
          efi = Some(args[i + 1])
        }
        if args[i] == "--link" && i + 1 < args.length() {
          links.push(args[i + 1])
        }
        if args[i] == "--level" {
          if i + 1 >= args.length() {
            println("ERROR\t--level 只接受 1、2 或 3\t[USAGE]")
            return 2
          }
          let parsed = Some(@string.parse_int(args[i + 1])) catch { _ => None }
          match parsed {
            Some(level) if level >= 1 && level <= 3 => name_level = level
            _ => {
              println("ERROR\t--level 只接受 1、2 或 3\t[USAGE]")
              return 2
            }
          }
        }
        if args[i] == "--boot-info-table" {
          boot_info_table = true
        }
        if args[i] == "--no-rr" {
          enable_rr = false
        }
        if args[i] == "--rr" && i + 1 < args.length() {
          let parsed = Some(@string.parse_int(args[i + 1])) catch { _ => None }
          match parsed {
            Some(version) if version == 109 || version == 112 =>
              rr_version = version
            _ => {
              println("ERROR\t--rr 只接受 109 或 112\t[USAGE]")
              return 2
            }
          }
        }
      }
      create_image(
        args[base + 1],
        args[base + 2],
        boot,
        efi,
        links,
        name_level,
        rr_version,
        boot_info_table,
        enable_rr,
      )
      return 0
    }
    if find_subcommand(command) is None {
      println("ERROR\tunknown subcommand: \{command}\t[CLI-UNKNOWN]")
      usage()
      return 2
    }
    if base + min_args(command) >= args.length() {
      println("ERROR\tmissing arguments for \{command}\t[CLI-ARGS]")
      usage()
      return 2
    }
    let path = if base + 2 < args.length() { args[base + 2] } else { "/" }
    let raw = @fs.read_file_to_bytes(args[base + 1])
    // UDF 命令只走 ECMA-167 这条路：纯 UDF 光盘（如蓝光）没有 ISO 9660 结构，
    // 先按 ISO 9660 打开会在错误的地方失败。
    if command == "udf-ls" {
      print_udf_listing(@mooniso.UdfImage::open(raw), path)
      return 0
    }
    if command == "udf-cat" {
      let udf_image = @mooniso.UdfImage::open(raw)
      // 可选 [offset] [length]：大文件按区间读取，避免整文件物化
      let offset = if base + 3 < args.length() {
        Some(@string.parse_int64(args[base + 3])) catch {
          _ => None
        }
      } else {
        None
      }
      let length = if base + 4 < args.length() {
        Some(@string.parse_int(args[base + 4])) catch {
          _ => None
        }
      } else {
        None
      }
      // 只给 offset 时 length 取 0，表示读到文件末尾
      let bytes = match offset {
        Some(off) => {
          let len = match length {
            Some(l) => l
            None => 0
          }
          udf_image.read_range(path, off, len)
        }
        None => udf_image.read_file(path)
      }
      println(@utf8.decode_lossy(bytes))
      return 0
    }
    let image = @mooniso.IsoImage::open(raw)
    if command == "info" {
      print_info(image)
    } else if command == "tree" {
      print_tree(image, path)
    } else if command == "verify" {
      // 体检发现问题时用退出码 1，脚本与 CI 才能据此判定
      let problems = verify_image(image)
      // 混合映像常同时带 UDF 树。ISO 侧的 validate 只走 ISO 树，
      // UDF 结构损坏不会被发现（实测破坏主 VDS 后 verify 曾报 OK）。
      // 判据：块 256 有合法 Anchor（tag id=2 且校验和正确）说明这是 UDF 映像。
      // 是 UDF 但打不开 -> 结构损坏，必须报；不是 UDF -> 跳过，不算问题。
      // 不能简单 try/catch 吞掉：那会把「UDF 损坏」当成「不是 UDF」。
      let looks_udf = looks_like_udf(raw)
      let udf_problems = try {
        let udf = @mooniso.UdfImage::open(raw)
        let rep = udf.validate()
        if rep.problems.length() > 0 {
          println("udf=true")
          for p in rep.problems {
            println("PROBLEM\t\{p}")
          }
        }
        rep.problems.length()
      } catch {
        _ =>
          if looks_udf {
            println("udf=true")
            println(
              "PROBLEM\tUDF 结构无法解析（块 256 的 Anchor 存在但卷描述符链损坏）",
            )
            1
          } else {
            0
          }
      }
      let total = problems + udf_problems
      if total == 0 {
        println("OK")
      } else {
        println("FAILED (\{total} problems)")
      }
      return if total > 0 { 1 } else { 0 }
    } else if command == "extract-all" {
      if base + 2 >= args.length() {
        usage()
        return 2
      }
      extract_all(image, "/", args[base + 2])
    } else if command == "ls" {
      print_listing(image, path)
    } else if command == "cat" {
      println(@utf8.decode_lossy(image.read_file(path)))
    } else {
      // extract 需要第三个参数：输出路径
      if base + 3 >= args.length() {
        usage()
        return 2
      }
      @fs.write_bytes_to_file(args[base + 3], image.read_file(path))
      println(
        "extracted \{path} -> \{args[base + 3]} (\{image.file_size(path)} bytes)",
      )
    }
    return 0
  } catch {
    @mooniso.IsoError::Truncated => {
      println("ERROR\ttruncated image\t[E119-TRUNCATED]")
      return 1
    }
    @mooniso.IsoError::BadBothEndian => {
      println("ERROR\tboth-endian fields disagree\t[E119-BOTH-ENDIAN]")
      return 1
    }
    @mooniso.IsoError::BadSignature => {
      println("ERROR\tnot an ISO 9660 image (missing CD001)\t[E119-SIGNATURE]")
      return 1
    }
    @mooniso.IsoError::BadDescriptor(code) => {
      println("ERROR\tbad volume descriptor (\{code})\t[E119-DESCRIPTOR]")
      return 1
    }
    @mooniso.IsoError::NotFound(p) => {
      println("ERROR\tno such path: \{p}\t[PATH-NOT-FOUND]")
      return 1
    }
    @mooniso.IsoError::NotDirectory(p) => {
      println("ERROR\tnot a directory: \{p}\t[PATH-NOT-DIR]")
      return 1
    }
    @mooniso.IsoError::IsDirectory(p) => {
      println("ERROR\tis a directory: \{p}\t[PATH-IS-DIR]")
      return 1
    }
    @mooniso.IsoError::IsSymlink(p) => {
      println("ERROR\tis a symlink: \{p}\t[PATH-IS-SYMLINK]")
      return 1
    }
    @mooniso.IsoError::HostIoError(msg) => {
      println("ERROR\tI/O: \{msg}\t[HOST-IO]")
      return 1
    }
    @mooniso.IsoError::UnsupportedLayout(name) => {
      println("ERROR\tunsupported image layout: \{name}\t[LAYOUT]")
      return 1
    }
    @mooniso.IsoError::BadDirectoryRecord(len) => {
      println("ERROR\tbad directory record (\{len} bytes)\t[E119-RECORD]")
      return 1
    }
    @fs.IOError::IOError(msg) => {
      println("ERROR\tI/O: \{msg}\t[HOST-IO]")
      return 1
    }
    _ => {
      println("ERROR\tunexpected failure\t[UNEXPECTED]")
      return 1
    }
  }
}

///|
fn main {
  let code = run_cli(@env.args())
  if code != 0 {
    @sys.exit(code)
  }
}
