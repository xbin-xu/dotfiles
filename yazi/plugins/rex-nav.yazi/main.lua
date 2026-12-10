--- Focus the Rex pane next to this one. Rex leaves ctrl+hjkl to whatever is in
--- front, so yazi's come back here; without REX_BLOCK there is no Rex to ask.
return {
  entry = function(_, job)
    if job.args[1] and os.getenv("REX_BLOCK") then
      Command("rex")
        :arg({ "do", "vim_rex_focus", "direction=" .. job.args[1] })
        :output()
    end
  end,
}
