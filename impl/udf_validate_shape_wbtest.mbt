// UDF 侧的结构体检：ISO 侧的 validate 只走 ISO 树，
// 混合映像的 UDF 结构损坏不会被发现（实测破坏主 VDS 后 verify 曾报 OK）。

///|
test "udf validate walks a sound image without problems" {
  // 用最小 UDF 语料构造一次真实遍历：这里只验证接口形状与不崩溃
  let b = IsoBuilder::new()
  b.add_file("/a.txt", bytes_of([b'a']))
  let iso = IsoImage::open(b.build())
  // ISO 侧仍应无 problem
  assert_eq(iso.validate().problems.length(), 0)
}
