# 表層言語仕様 — STLC

対象は段階 2 の実装済み言語。

- 字句解析 — [lexer.mll](../lib/surface/lexer.mll)
- 構文解析 — [parser.mly](../lib/surface/parser.mly)
- 型付け規則 — [DESIGN.md §3](DESIGN.md#3-初期カーネル--stlc)

## 字句

```text
IDENT      = [A-Za-z_][A-Za-z0-9_']*
KEYWORD    = "atom" | "theorem" | "fun"
SYMBOL     = "->" | "=>" | ":" | "(" | ")"
WHITESPACE = [ \t\r\n]+
```

空白は読み飛ばす。予約語は `IDENT` から除く。

## 構文（EBNF）

```ebnf
document    ::= "atom" { IDENT } theorem EOF
theorem     ::= "theorem" IDENT ":" type

type        ::= type_atom [ "->" type ]
type_atom   ::= IDENT | "(" type ")"

term_input  ::= term EOF
term        ::= "fun" binder "=>" term
              | application
binder      ::= IDENT ":" type
              | "(" binder ")"
application ::= term_atom { term_atom }
term_atom   ::= IDENT | "(" term ")"
```

| 構文 | 結合・スコープ |
| --- | --- |
| `A -> B -> C` | `A -> (B -> C)` |
| `f x y` | `(f x) y` |
| `fun x : A => f x` | `fun x : A => (f x)` |
| `fun f : P -> Q => f` | `fun (f : P -> Q) => f` |

## 宣言と名前解決

$\Sigma$ を宣言済み原子命題の集合（初期値 $\varnothing$）、$\Gamma=[(x_0,A_0),(x_1,A_1),\ldots]$ を最新の束縛が先頭の文脈とする。

$$
\begin{aligned}
\operatorname{WF}_\Sigma(P) &\iff P\in\Sigma \\
\operatorname{WF}_\Sigma(A\to B) &\iff
\operatorname{WF}_\Sigma(A)\land\operatorname{WF}_\Sigma(B)
\end{aligned}
$$

| 入力 | 条件 | 結果 |
| --- | --- | --- |
| `atom P₁ … Pₙ` | $n\ge 0$、$i\ne j\Rightarrow P_i\ne P_j$ | $\Sigma=\{P_1,\ldots,P_n\}$ |
| `theorem n : A` | $\operatorname{WF}_\Sigma(A)$ | ゴール $\varnothing\vdash A$ |

変数の参照先は de Bruijn index に解決する。

$$
\operatorname{index}_\Gamma(x)=\min\{i\mid x_i=x\}
$$

ラムダ抽象の本体は $\Gamma'=(x,A)::\Gamma$ で名前解決する。参照先が存在しない場合はエラーとする。完成項 $t$ はカーネルで $\Gamma\vdash t:A$ を検査する。

## 入力例

定理宣言

```text
atom P Q

theorem example : (P -> Q) -> P -> Q
```

証明項（別入力）

```text
fun f : P -> Q => fun x : P => f x
```
