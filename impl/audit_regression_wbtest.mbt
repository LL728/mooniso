// 审计发现的缺陷回归：同名大小写、8 层目录自洽、symlink 判定、超长名报错定位。

///|
/// 缺陷 1：同目录下仅大小写不同的两个文件，read_file 必须按名字精确寻址。
test "case-twin files are read by exact name, not by case-insensitive fallback" {
  let builder = IsoBuilder::new()
  builder.add_file("/lower.txt", bytes_of([b'l']))
  builder.add_file("/LOWER.TXT", bytes_of([b'u']))
  let image = IsoImage::open(builder.build())
  assert_eq(image.walk("/").length(), 2)
  assert_eq(image.read_file("/lower.txt")[0], b'l')
  assert_eq(image.read_file("/LOWER.TXT")[0], b'u')
}

///|
/// 精确名不存在时仍允许大小写不敏感回退（对上一条不能过度收紧）。
test "case-insensitive fallback still works when no exact name exists" {
  let builder = IsoBuilder::new()
  builder.add_file("/HELLO.TXT", bytes_of([b'h']))
  let image = IsoImage::open(builder.build())
  assert_eq(image.read_file("/hello.txt")[0], b'h')
}

///|
/// 缺陷 2：8 层目录是 builder 允许的合法输入，validate 不能据此报越界。
test "an eight level directory tree validates clean" {
  let builder = IsoBuilder::new()
  let mut path = ""
  for i = 1; i <= 8; i = i + 1 {
    path = path + "/d" + i.to_string()
    builder.add_directory(path)
  }
  builder.add_file(path + "/x.txt", bytes_of([b'x']))
  let image = IsoImage::open(builder.build())
  let report = image.validate()
  assert_eq(report.problems.length(), 0)
  assert_eq(image.read_file(path + "/x.txt")[0], b'x')
}

///|
/// 缺陷 3：超长名前缀报错必须指出是哪个文件，便于定位。
test "record-too-long names the offending file" {
  let builder = IsoBuilder::new()
  builder.add_file("/" + "LONGNAME".repeat(30) + ".txt", bytes_of([b'x']))
  let message = try {
    let _ = builder.build()
    "built"
  } catch {
    UnsupportedLayout(name) => name
    _ => "other-error"
  }
  assert_true(message.has_prefix("iso9660-record-too-long"))
  assert_true(message.contains("LONGNAME"))
}

///|
/// 超长名的错误信息要给出可执行的处置方式，而不只是「未实现」。
test "record-too-long message tells the user what to do" {
  let builder = IsoBuilder::new()
  builder.add_file("/" + "LONGNAME".repeat(30) + ".txt", bytes_of([b'x']))
  let message = try {
    let _ = builder.build()
    "built"
  } catch {
    UnsupportedLayout(name) => name
    _ => "other-error"
  }
  assert_true(message.contains("请缩短文件名"))
}
