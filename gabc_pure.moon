-- Adaptateur PUR pour le CLI et tout usage hors KOReader (redbean, EPUB,
-- outils). Aucun require KOReader, aucun FFI, aucun fork Android :
--   sha1        SHA1 Lua (gabc_sha1)
--   open_db     sqlite3 en sous-processus (gabc_sqlite_cli)
--   fs/io       chemins locaux
--   load_font   police factice exsurge (gabc_fake)
--   rasterize   absent : le CLI produit du SVG, pas de PNG
--   log         journal sur stdout/stderr

sha1 = require "gabc_sha1"
sqlite = require "gabc_sqlite_cli"
fake = require "gabc_fake"

M = {
  :sha1

  open_db: (path) -> sqlite.open path

  fs: {
    attributes: (path, name) ->
      return nil unless path and name
      f = io.open path, "rb"
      return nil unless f
      f\close!
      "file"
    mkdir: (path) ->
      ok, err, code = os.execute "mkdir -p '" .. (tostring path)\gsub("'", "'\\''") .. "'"
      ok or err == 0 or code == 0
  }

  data_dir: -> "tmp/api-cache"

  read_setting: -> nil

  load_font: (text_font) -> fake.load!

  font_sizes: -> 12, 18

  scale: (n) -> n

  load_mupdf: -> nil, "MuPDF absent hors KOReader"

  can_rasterize: -> false, "rastérisation PNG non injectée"

  rasterize: -> nil, "rastérisation PNG non injectée"
  rasterize_many: -> nil, "rastérisation PNG non injectée"

  tr: (text) -> text

  log: {
    warn: (msg) -> io.stderr\write tostring(msg) .. "\n"
    info: (msg) -> print msg
  }
}

M
