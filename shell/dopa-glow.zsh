# dopa-glow: zsh integration
# コマンドが成功すると背景が虹色に光り、打ったコマンドのあたりから虹の波紋が広がる。
#   無効化: DOPA_GLOW_SUCCESS=0   波紋だけ無効: DOPA_GLOW_RIPPLE=0

[[ -o interactive ]] || return 0
autoload -Uz add-zsh-hook

# 本体の場所: $DOPA_GLOW_BIN > PATH > ~/.local/bin
typeset -g _rg_bin=${DOPA_GLOW_BIN:-${commands[dopa-glow]:-$HOME/.local/bin/dopa-glow}}
typeset -g _rg_ran=0 _rg_cmdlen=0 _rg_bg_saved=0

# 端末に問い合わせて、終端文字 $2 まで（または ESC \ まで）の応答を REPLY に入れる
_rg_query() {
  local c reply=''
  print -n -- $1 > $TTY
  while read -rs -t 0.2 -k 1 c < $TTY; do
    reply+=$c
    [[ $c == $2 || $reply == *$'\e\\' ]] && break
    (( $#reply > 64 )) && break
  done
  REPLY=$reply
  [[ -n $reply ]]
}

# 初回だけ元の背景色と文字色を記録する
# （OSC 111 / 110 で既定色に戻せない端末でも元の色に戻すため。文字色は虹色と混ぜる元にもなる）
_rg_save_bg() {
  setopt local_options extended_glob
  _rg_bg_saved=1
  local osc kind
  for osc kind in 11 bg 10 fg; do
    _rg_query $'\e]'$osc$';?\a' $'\a' || continue
    [[ $REPLY == (#b)*(rgb:[0-9a-fA-F/]##)* ]] && $_rg_bin save-$kind $TTY $match[1]
  done
}

# 波紋の中心を「打ったコマンドの真ん中あたり」にして波紋を出す
_rg_ripple() {
  _rg_query $'\e[6n' R || return
  local row=${${REPLY##*\[}%%;*}
  [[ $row == <-> ]] || return

  # プロンプトの表示幅（色指定のエスケープと、複数行の上の行は除く）
  local p=${(%)PS1}
  p=${p##*$'\n'}
  p=${(S)p//$'\e'\[*m/}

  local col=$(( ${#p} + _rg_cmdlen / 2 + 1 ))
  (( col > COLUMNS )) && col=$COLUMNS
  (( row > 1 )) && (( row-- ))
  $_rg_bin ripple $TTY $row $col $LINES $COLUMNS
}

_rg_preexec() {
  _rg_ran=1
  _rg_cmdlen=${#1}
}

_rg_precmd() {
  local st=$?
  (( _rg_ran )) || return 0    # Enter だけのときは何もしない
  _rg_ran=0
  [[ ${DOPA_GLOW_SUCCESS:-1} == 0 ]] && return 0

  if (( st == 0 )); then
    (( _rg_bg_saved )) || _rg_save_bg
    $_rg_bin ok $TTY
    [[ ${DOPA_GLOW_RIPPLE:-1} != 0 && -t 0 ]] && _rg_ripple
  elif (( st != 130 )); then  # Ctrl-C は失敗扱いしない
    $_rg_bin fail $TTY
  fi
  return 0
}

add-zsh-hook preexec _rg_preexec
# 他の precmd より先に $? を読むため、先頭に登録する
precmd_functions=(_rg_precmd ${precmd_functions:#_rg_precmd})
