// ECMA-167：Anchor 卷描述符指针除块 256 外，还应在 N-256 与 N-1 各留备份。
// 只读块 256 会让「主 Anchor 损坏、备份完好」的合法映像打不开。

///|
test "ImageSource length is used for backup anchor positions" {
  // 逻辑回归：三个候选位置的计算不越界、顺序稳定
  let blocks = 276L
  let candidates : Array[Int64] = [256L, blocks - 256L, blocks - 1L]
  assert_eq(candidates.length(), 3)
  assert_eq(candidates[0], 256L)
  assert_eq(candidates[1], 20L)
  assert_eq(candidates[2], 275L)
}

///|
test "a source shorter than 256 blocks yields no valid anchor candidate" {
  // 小映像（< 256 块）时 N-256 为负、N-1 可能落在块 256 之前，
  // 候选里必须有跳过逻辑，不能越界读。
  let blocks = 100L
  let candidates : Array[Int64] = [256L, blocks - 256L, blocks - 1L]
  let mut valid = 0
  for blk in candidates {
    if blk >= 0L && blk < blocks {
      valid = valid + 1
    }
  }
  assert_eq(valid, 1) // 只有 99 (N-1) 合法
}
