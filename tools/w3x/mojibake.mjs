// GBK 乱码修复：把「UTF-8 字节被按 GBK 解码」产生的乱码还原
let GBK_ENC = null;
function buildGbkEnc() {
  const dec = new TextDecoder("gbk");
  const m = new Map();
  for (let b1 = 0x81; b1 <= 0xfe; b1++) {
    for (let b2 = 0x40; b2 <= 0xff; b2++) {
      if (b2 === 0x7f) continue;
      const ch = dec.decode(Buffer.from([b1, b2]));
      if (ch.length === 1 && !m.has(ch)) m.set(ch, [b1, b2]);
    }
  }
  for (let b = 0; b < 0x80; b++) m.set(String.fromCharCode(b), [b]);
  return m;
}
const MARK = /[涓鍧鐜銆锛寮绉鏄鍦鎴鍚鍏鍒鑻绋缁缂缃鍓鏃鏂鏉鏋鏌鐨鐩鐭鐮鍐鍑鍖鍔鍕鍙鍛鍝鍞鍟鍠鍩鍭鍮鍯鍰鍱鍲鍳鍴鍛鍼鍽鍿]/;

export function fixText(s) {
  if (!s || typeof s !== "string") return s;
  if (!MARK.test(s) && !/[\uFFFD]/.test(s)) return s;
  if (!GBK_ENC) GBK_ENC = buildGbkEnc();
  const cleaned = s.replace(/\uFFFD/g, "");
  const out = [];
  for (const ch of cleaned) {
    const v = GBK_ENC.get(ch);
    if (v) out.push(...v);
  }
  if (!out.length) return s;
  let fixed;
  try { fixed = new TextDecoder("utf-8", { fatal: true }).decode(Buffer.from(out)); } catch { return s; }
  if (!fixed) return s;
  if (/[\u0000-\u0008\u000e-\u001f]/.test(fixed)) return s;
  if (!/[\u4e00-\u9fffA-Za-z0-9]/.test(fixed)) return s;
  if (/[\uFFFD]/.test(fixed)) return s;
  return fixed;
}