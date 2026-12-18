{ hmPkgs, ... }:

{
  extraPackages = [ hmPkgs.curl ];

  extraConfigLua = ''
    do
      local M = {}
      _G.DynaLT = M

      local ns = vim.api.nvim_create_namespace("dyna_languagetool")
      local dict_dir = vim.fn.stdpath("data") .. "/languagetool"
      local dict_path = dict_dir .. "/dictionary.txt"

      local DEBOUNCE_MS = 1200
      local MAX_CONCURRENT = 5
      local MAX_BATCH_BYTES = 2800
      local CACHE_LIMIT = 2000

      local resolved_url = nil
      local probing_url = false
      local probe_waiters = {}
      local last_offline_notify = 0

      local cache = {}
      local cache_keys = {}
      local buf_timers = {}
      local buf_gen = {}
      local buf_inflight = {}
      local buf_ignored_words = {}
      local ignored_rules = {
        FRENCH_WHITESPACE = true,
      }
      local user_dict = {}

      -- Load persistent personal dictionary
      local function load_dict()
        user_dict = {}
        local f = io.open(dict_path, "r")
        if not f then return end
        for line in f:lines() do
          local w = vim.trim(line):lower()
          if w ~= "" then user_dict[w] = true end
        end
        f:close()
      end
      load_dict()

      local function add_to_dict(word)
        local w = vim.trim(word):lower()
        if w == "" or user_dict[w] then return end
        user_dict[w] = true
        vim.fn.mkdir(dict_dir, "p")
        local f = io.open(dict_path, "a")
        if f then
          f:write(w .. "\n")
          f:close()
        end
      end

      -- Diacritic stripping for safe French accent detection & classification
      local ACCENT_MAP = {
        ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e",
        ["É"] = "E", ["È"] = "E", ["Ê"] = "E", ["Ë"] = "E",
        ["à"] = "a", ["â"] = "a", ["ä"] = "a",
        ["À"] = "A", ["Â"] = "A", ["Ä"] = "A",
        ["ù"] = "u", ["û"] = "u", ["ü"] = "u",
        ["Ù"] = "U", ["Û"] = "U", ["Ü"] = "U",
        ["î"] = "i", ["ï"] = "i",
        ["Î"] = "I", ["Ï"] = "I",
        ["ô"] = "o", ["ö"] = "o",
        ["Ô"] = "O", ["Ö"] = "O",
        ["ç"] = "c", ["Ç"] = "C",
        ["ÿ"] = "y", ["Ÿ"] = "Y",
        ["œ"] = "oe", ["Œ"] = "OE",
        ["æ"] = "ae", ["Æ"] = "AE",
      }

      local function strip_accents(s)
        local out = s
        for k, v in pairs(ACCENT_MAP) do
          if out:find(k, 1, true) then
            out = out:gsub(k, v)
          end
        end
        return out
      end

      local function has_french_accent(s)
        for k, _ in pairs(ACCENT_MAP) do
          if s:find(k, 1, true) then return true end
        end
        return false
      end

      -- Lightweight FR vs EN classifier (works even on unaccented French!)
      local FR_WORDS = {}
      for _, w in ipairs({
        "le", "la", "les", "un", "une", "des", "du", "au", "aux", "de",
        "et", "est", "sont", "sommes", "etes", "dans", "pour", "avec", "sur", "par",
        "pas", "plus", "que", "qui", "quoi", "dont", "ou", "mais", "donc", "car",
        "comme", "si", "je", "tu", "il", "elle", "nous", "vous", "ils", "elles",
        "ce", "cet", "cette", "ces", "mon", "ma", "mes", "ton", "ta", "tes",
        "son", "sa", "ses", "notre", "votre", "leur", "leurs",
        "tout", "tous", "toute", "toutes", "bien", "tres", "deja", "apres", "avant",
        "aussi", "meme", "etre", "avoir", "faire", "aller", "suis", "etait", "etais",
        "etaient", "ete", "peut", "peuvent", "doit", "doivent", "faut", "ca", "ici",
        "chez", "sans", "sous", "vers", "entre", "contre", "pendant", "depuis",
        "alors", "ensuite", "enfin", "quand", "comment", "pourquoi", "beaucoup",
        "peu", "trop", "assez", "toujours", "jamais", "encore", "rien", "autre",
        "autres", "chaque", "quelque", "quelques", "plusieurs", "aucun", "aucune",
        "francais", "francaise", "quebec", "ecole", "etude", "etudes", "probleme",
        "problemes", "systeme", "systemes", "reponse", "reponses", "methode",
        "exemple", "exemples", "chapitre", "cours", "travail", "devoir", "devoirs",
        "texte", "auteur", "histoire", "societe", "politique", "economie", "idee",
        "idees", "annee", "annees", "matiere", "niveau", "donnee", "donnees",
        "creer", "cree", "general", "generale", "different", "differente",
        "interessant", "interessante", "necessaire", "premier", "premiere",
        "deuxieme", "dernier", "derniere", "nouveau", "nouvelle", "seulement",
        "vraiment", "egalement", "cependant", "pourtant", "parce", "puisque",
        "tandis", "malgre", "selon", "donne", "permet", "utilise", "utiliser",
        "eleve", "eleves", "professeur", "classe", "resume", "analyse",
      }) do FR_WORDS[w] = true end

      local EN_WORDS = {}
      for _, w in ipairs({
        "the", "and", "is", "are", "was", "were", "be", "been", "being",
        "have", "has", "had", "do", "does", "did", "will", "would", "shall",
        "should", "can", "could", "may", "might", "must", "of", "to", "in",
        "for", "with", "at", "by", "from", "about", "into", "through", "during",
        "before", "after", "above", "below", "between", "under", "again",
        "further", "then", "once", "here", "there", "when", "where", "why",
        "how", "all", "any", "both", "each", "few", "more", "most", "other",
        "some", "such", "no", "nor", "not", "only", "own", "same", "so", "than",
        "too", "very", "just", "but", "if", "because", "until", "while", "that",
        "this", "these", "those", "which", "who", "whom", "what", "he", "she",
        "it", "we", "they", "them", "their", "his", "her", "its", "our", "your",
        "my", "you", "me", "him", "us", "an", "today", "tomorrow", "yesterday",
        "homework", "exam", "review", "back", "learned", "mixed", "english",
        "french", "however", "therefore", "although", "example", "system",
        "problem", "function", "method", "object", "value", "return", "using",
        "used", "make", "makes", "made", "need", "needs", "want", "wants",
        "like", "work", "works", "working", "thing", "things", "way", "time",
        "good", "new", "first", "last", "long", "great", "little", "right",
        "still", "also", "even", "never", "always", "something", "nothing",
        "everything", "summary", "chapter", "because", "really", "actually",
      }) do EN_WORDS[w] = true end

      local function classify_fr_en(text, fallback_lang)
        local fr, en = 0, 0

        -- Strong script/apostrophe cues
        for k, _ in pairs(ACCENT_MAP) do
          local _, n = text:gsub(k, "")
          if n > 0 then fr = fr + (n * 3) end
        end

        local lower_ascii = strip_accents(text):lower()

        -- French elisions: l'ecole, c'est, d'un, j'ai, n'est, s'il, qu'on, aujourd'hui
        for _ in lower_ascii:gmatch("%f[%a][lcdjnsmt]'%a") do fr = fr + 3 end
        for _ in lower_ascii:gmatch("%f[%a]qu'%a") do fr = fr + 3 end
        if lower_ascii:find("aujourd'hui", 1, true) then fr = fr + 4 end

        -- English contractions: don't, it's, we're, I've, I'm, won't, they'll
        for _ in lower_ascii:gmatch("%a't%f[%A]") do en = en + 3 end
        for _ in lower_ascii:gmatch("%a're%f[%A]") do en = en + 3 end
        for _ in lower_ascii:gmatch("%a've%f[%A]") do en = en + 3 end
        for _ in lower_ascii:gmatch("%a'll%f[%A]") do en = en + 3 end
        for _ in lower_ascii:gmatch("%f[%a]i'm%f[%A]") do en = en + 3 end
        for _ in lower_ascii:gmatch("%f[%a]it's%f[%A]") do en = en + 3 end
        for _ in lower_ascii:gmatch("%f[%a]that's%f[%A]") do en = en + 3 end

        for word in lower_ascii:gmatch("%a+") do
          if FR_WORDS[word] then fr = fr + 2 end
          if EN_WORDS[word] then en = en + 2 end
        end

        if fr > en then return "fr-CA" end
        if en > fr then return "en-US" end
        return fallback_lang or "auto"
      end

      -- Abbreviations that should NOT trigger a sentence split
      local ABBREVS = {
        mr = true, mrs = true, ms = true, dr = true, mme = true, mlle = true,
        prof = true, etc = true, vs = true, fig = true, no = true, ex = true,
        eg = true, ie = true, p = true, pp = true, cf = true, st = true,
        ch = true, vol = true, art = true,
      }

      -- Split a line into sentence segments with 0-based byte_col
      local function split_sentences(line)
        local segs = {}
        local n = #line
        local start_idx = 1
        local i = 1

        while i <= n do
          local p_start, p_end = line:find("[%.%!%?]+%s+", i)
          if not p_start then break end

          local punct = line:sub(p_start, p_start)
          local should_split = true
          if punct == "." then
            local before = line:sub(start_idx, p_start - 1)
            local last_tok = before:match("([%w]+)$")
            if last_tok then
              local lt = last_tok:lower()
              if #lt == 1 or ABBREVS[lt] or lt:match("^%d+$") then
                should_split = false
              end
            end
          end

          if should_split then
            local seg_text = line:sub(start_idx, p_end):gsub("%s+$", "")
            if seg_text:match("%S") then
              local lead = seg_text:match("^(%s*)") or ""
              local trimmed = seg_text:sub(#lead + 1)
              table.insert(segs, {
                byte_col = (start_idx - 1) + #lead,
                text = trimmed,
              })
            end
            start_idx = p_end + 1
          end
          i = p_end + 1
        end

        if start_idx <= n then
          local rest = line:sub(start_idx):gsub("%s+$", "")
          if rest:match("%S") then
            local lead = rest:match("^(%s*)") or ""
            local trimmed = rest:sub(#lead + 1)
            table.insert(segs, {
              byte_col = (start_idx - 1) + #lead,
              text = trimmed,
            })
          end
        end

        return segs
      end

      -- Build checked segments for buffer according to language mode
      local function build_segments(lines, mode)
        local segments = {}
        local prev_lang = nil

        for lnum0, line in ipairs(lines) do
          local idx0 = lnum0 - 1
          -- Skip empty lines, pure punctuation dividers, or URL-only lines
          if line:match("%a") and not line:match("^%s*https?://%S+%s*$") then
            if mode == "fr-CA" or mode == "en-US" then
              local lead = line:match("^(%s*)") or ""
              local trimmed = line:sub(#lead + 1):gsub("%s+$", "")
              if trimmed ~= "" then
                table.insert(segments, {
                  lnum = idx0,
                  byte_col = #lead,
                  text = trimmed,
                  lang = mode,
                })
              end
            else
              local raw_segs = split_sentences(line)
              local classified = {}
              for _, s in ipairs(raw_segs) do
                local lang = classify_fr_en(s.text, prev_lang)
                if lang == "fr-CA" or lang == "en-US" then
                  prev_lang = lang
                end
                table.insert(classified, {
                  lnum = idx0,
                  byte_col = s.byte_col,
                  text = s.text,
                  lang = lang,
                })
              end

              -- Merge adjacent segments on the same line that share the same language
              for _, seg in ipairs(classified) do
                local last = segments[#segments]
                if last and last.lnum == seg.lnum and last.lang == seg.lang then
                  local end_byte = seg.byte_col + #seg.text
                  last.text = line:sub(last.byte_col + 1, end_byte)
                else
                  table.insert(segments, seg)
                end
              end
            end
          end
        end

        return segments
      end

      -- Endpoint discovery (supports Linux laptop, desktop, and Windows/WSL)
      local function get_candidate_urls()
        local explicit = vim.g.languagetool_url or vim.env.LANGUAGETOOL_URL
        if explicit and explicit ~= "" then
          return { (explicit:gsub("/+$", "")) }
        end

        local urls = {
          "http://127.0.0.1:8081",
          "http://127.0.0.1:8010",
        }

        local is_wsl = false
        local vf = io.open("/proc/version", "r")
        if vf then
          local content = vf:read("*a") or ""
          vf:close()
          if content:lower():find("microsoft", 1, true) then
            is_wsl = true
          end
        end

        if is_wsl then
          local seen = {}
          local rf = io.open("/etc/resolv.conf", "r")
          if rf then
            for line in rf:lines() do
              local ip = line:match("^%s*nameserver%s+([%d%.]+)")
              if ip and ip ~= "127.0.0.1" and not seen[ip] then
                seen[ip] = true
                table.insert(urls, "http://" .. ip .. ":8081")
                table.insert(urls, "http://" .. ip .. ":8010")
              end
            end
            rf:close()
          end
        end

        return urls
      end

      local function ensure_url(cb)
        if resolved_url then
          cb(resolved_url)
          return
        end
        table.insert(probe_waiters, cb)
        if probing_url then return end
        probing_url = true

        local candidates = get_candidate_urls()
        local function try_next(i)
          if i > #candidates then
            probing_url = false
            local waiters = probe_waiters
            probe_waiters = {}
            for _, fn in ipairs(waiters) do fn(nil) end
            return
          end
          local u = candidates[i]
          vim.system({ "curl", "-fsS", "--max-time", "1.5", u .. "/v2/languages" }, { text = true }, function(res)
            vim.schedule(function()
              if res.code == 0 and res.stdout and res.stdout:sub(1, 1) == "[" then
                resolved_url = u
                probing_url = false
                local waiters = probe_waiters
                probe_waiters = {}
                for _, fn in ipairs(waiters) do fn(resolved_url) end
              else
                try_next(i + 1)
              end
            end)
          end)
        end

        try_next(1)
      end

      local function cache_put(key, val)
        if cache[key] == nil then
          table.insert(cache_keys, key)
          if #cache_keys > CACHE_LIMIT then
            local oldest = table.remove(cache_keys, 1)
            cache[oldest] = nil
          end
        end
        cache[key] = val
      end

      -- Safe French accent finder: returns replacement that ONLY adds/fixes accents (never changes base word)
      local function find_safe_accent(orig, replacements)
        if not orig or orig == "" or not replacements then return nil end
        local orig_stripped = strip_accents(orig)
        local orig_lower = orig_stripped:lower()

        -- Pass 1: exact case + diacritic-only match (e.g. Deja->Déjà, ecole->école, a->à, suis alle->suis allé)
        for i = 1, math.min(#replacements, 10) do
          local r = replacements[i]
          if r and r ~= orig and strip_accents(r) == orig_stripped and has_french_accent(r) then
            return r
          end
        end

        -- Pass 2: proper-noun capitalization + accent (e.g. quebec -> Québec, skip tiny 1-2 char words)
        if #orig_stripped >= 3 then
          for i = 1, math.min(#replacements, 5) do
            local r = replacements[i]
            if r and r ~= orig and strip_accents(r):lower() == orig_lower and has_french_accent(r) then
              return r
            end
          end
        end

        return nil
      end

      -- Build disabled rules comma string
      local function disabled_rules_param()
        local list = {}
        for id, disabled in pairs(ignored_rules) do
          if disabled then table.insert(list, id) end
        end
        table.sort(list)
        return table.concat(list, ",")
      end

      -- Convert cached segment matches into Neovim diagnostics for buffer
      local function publish_diagnostics(buf, segments)
        if not vim.api.nvim_buf_is_valid(buf) then return end
        local diags = {}
        local b_ign = buf_ignored_words[buf] or {}

        for _, seg in ipairs(segments) do
          local key = seg.lang .. "\0" .. seg.text
          local matches = cache[key]
          if matches then
            for _, m in ipairs(matches) do
              local orig = seg.text:sub(m.b_start + 1, m.b_end)
              local orig_l = orig:lower()
              if not ignored_rules[m.rule_id] and not user_dict[orig_l] and not b_ign[orig_l] then
                local accent = find_safe_accent(orig, m.replacements)
                local preview = {}
                if accent then
                  table.insert(preview, accent)
                end
                for _, r in ipairs(m.replacements) do
                  if #preview >= 3 then break end
                  if r ~= accent then table.insert(preview, r) end
                end

                local base_msg = (m.short_msg and m.short_msg ~= "") and m.short_msg or m.message
                if #preview > 0 then
                  base_msg = base_msg .. " → " .. table.concat(preview, ", ")
                end

                local is_spelling = (m.issue_type == "misspelling") or (accent ~= nil)
                table.insert(diags, {
                  lnum = seg.lnum,
                  end_lnum = seg.lnum,
                  col = seg.byte_col + m.b_start,
                  end_col = seg.byte_col + m.b_end,
                  severity = is_spelling and vim.diagnostic.severity.WARN or vim.diagnostic.severity.INFO,
                  source = "LanguageTool (" .. (m.lang or seg.lang) .. ")",
                  code = m.rule_id,
                  message = base_msg,
                  user_data = {
                    lt = {
                      orig = orig,
                      replacements = m.replacements,
                      safe_accent = accent,
                      rule_id = m.rule_id,
                      message = m.message,
                      lang = m.lang or seg.lang,
                    },
                  },
                })
              end
            end
          end
        end

        vim.diagnostic.set(ns, buf, diags)
      end

      -- Send one batch of segments sharing a language to LanguageTool HTTP API
      local function check_batch(url, lang, batch_segs, cb)
        local parts = {}
        local spans = {}
        local u16_pos = 0

        for idx, seg in ipairs(batch_segs) do
          if idx > 1 then
            table.insert(parts, "\n\n")
            u16_pos = u16_pos + 2
          end
          local u16_len = vim.str_utfindex(seg.text, "utf-16")
          table.insert(parts, seg.text)
          table.insert(spans, {
            seg = seg,
            u16_start = u16_pos,
            u16_end = u16_pos + u16_len,
            u16_len = u16_len,
            matches = {},
          })
          u16_pos = u16_pos + u16_len
        end

        local payload = table.concat(parts)
        local cmd = {
          "curl", "-sS", "--max-time", "10",
          "-X", "POST", url .. "/v2/check",
          "--data-urlencode", "text@-",
          "-d", "language=" .. lang,
        }
        if lang == "auto" then
          table.insert(cmd, "-d")
          table.insert(cmd, "preferredVariants=en-US,fr-CA")
        end
        local dr = disabled_rules_param()
        if dr ~= "" then
          table.insert(cmd, "-d")
          table.insert(cmd, "disabledRules=" .. dr)
        end

        vim.system(cmd, { text = true, stdin = payload }, function(res)
          vim.schedule(function()
            if res.code ~= 0 or not res.stdout or res.stdout == "" then
              cb(false)
              return
            end

            local ok, data = pcall(vim.json.decode, res.stdout)
            if not ok or type(data) ~= "table" then
              cb(false)
              return
            end

            local detected = (data.language and data.language.code) or lang
            -- Guard: if auto-detection picked a language other than EN/FR (e.g. Spanish on a short heading),
            -- skip false matches rather than spamming bogus suggestions.
            if lang == "auto" and not detected:match("^en") and not detected:match("^fr") then
              for _, sp in ipairs(spans) do
                cache_put(sp.seg.lang .. "\0" .. sp.seg.text, {})
              end
              cb(true)
              return
            end

            for _, m in ipairs(data.matches or {}) do
              local off = m.offset or 0
              local len = m.length or 0
              for _, sp in ipairs(spans) do
                if off >= sp.u16_start and off < sp.u16_end then
                  local rel_start = off - sp.u16_start
                  local rel_end = math.min(sp.u16_len, rel_start + len)
                  local ok_s, b_start = pcall(vim.str_byteindex, sp.seg.text, "utf-16", rel_start)
                  local ok_e, b_end = pcall(vim.str_byteindex, sp.seg.text, "utf-16", rel_end)
                  if ok_s and ok_e and b_end > b_start then
                    local repls = {}
                    for i = 1, math.min(#(m.replacements or {}), 12) do
                      local val = m.replacements[i] and m.replacements[i].value
                      if val then table.insert(repls, val) end
                    end
                    table.insert(sp.matches, {
                      b_start = b_start,
                      b_end = b_end,
                      message = m.message or "",
                      short_msg = m.shortMessage or "",
                      rule_id = (m.rule and m.rule.id) or "LT",
                      issue_type = (m.rule and m.rule.issueType) or "",
                      replacements = repls,
                      lang = detected,
                    })
                  end
                  break
                end
              end
            end

            for _, sp in ipairs(spans) do
              cache_put(sp.seg.lang .. "\0" .. sp.seg.text, sp.matches)
            end
            cb(true)
          end)
        end)
      end

      function M.check(buf, opts)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
        opts = opts or {}
        if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then return end

        local mode = vim.b[buf].lt_mode or "auto"
        local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
        local segments = build_segments(lines, mode)

        buf_gen[buf] = (buf_gen[buf] or 0) + 1
        local my_gen = buf_gen[buf]

        if opts.force then
          for _, seg in ipairs(segments) do
            cache[seg.lang .. "\0" .. seg.text] = nil
          end
        end

        -- Collect unique uncached segments grouped by language
        local by_lang = {}
        local seen_key = {}
        for _, seg in ipairs(segments) do
          local key = seg.lang .. "\0" .. seg.text
          if cache[key] == nil and not seen_key[key] then
            seen_key[key] = true
            by_lang[seg.lang] = by_lang[seg.lang] or {}
            table.insert(by_lang[seg.lang], seg)
          end
        end

        -- Build batches capped at MAX_BATCH_BYTES (keep rare "auto" segments single so each detects independently)
        local batches = {}
        for lang, segs in pairs(by_lang) do
          local cur = {}
          local cur_bytes = 0
          for _, seg in ipairs(segs) do
            local sz = #seg.text + 2
            if #cur > 0 and (lang == "auto" or cur_bytes + sz > MAX_BATCH_BYTES) then
              table.insert(batches, { lang = lang, segs = cur })
              cur = {}
              cur_bytes = 0
            end
            table.insert(cur, seg)
            cur_bytes = cur_bytes + sz
          end
          if #cur > 0 then
            table.insert(batches, { lang = lang, segs = cur })
          end
        end

        if #batches == 0 then
          buf_inflight[buf] = false
          publish_diagnostics(buf, segments)
          if opts.on_done then opts.on_done(true) end
          return
        end

        buf_inflight[buf] = true
        ensure_url(function(url)
          if buf_gen[buf] ~= my_gen or not vim.api.nvim_buf_is_valid(buf) then
            buf_inflight[buf] = false
            return
          end

          if not url then
            buf_inflight[buf] = false
            local now = os.time()
            if not opts.silent or (now - last_offline_notify) > 60 then
              last_offline_notify = now
              vim.notify("LanguageTool server not reachable (tried 127.0.0.1:8081 / WSL host)", vim.log.levels.WARN)
            end
            if opts.on_done then opts.on_done(false) end
            return
          end

          local next_idx = 1
          local done_count = 0
          local had_error = false

          local function pump()
            if buf_gen[buf] ~= my_gen or not vim.api.nvim_buf_is_valid(buf) then
              buf_inflight[buf] = false
              return
            end
            while next_idx <= #batches and (next_idx - 1 - done_count) < MAX_CONCURRENT do
              local b = batches[next_idx]
              next_idx = next_idx + 1
              check_batch(url, b.lang, b.segs, function(ok)
                done_count = done_count + 1
                if not ok then had_error = true end
                if buf_gen[buf] ~= my_gen or not vim.api.nvim_buf_is_valid(buf) then
                  buf_inflight[buf] = false
                  return
                end
                if done_count >= #batches then
                  buf_inflight[buf] = false
                  if had_error then
                    -- Reset resolved_url in case server restarted on another port
                    resolved_url = nil
                  end
                  publish_diagnostics(buf, segments)
                  if opts.on_done then opts.on_done(not had_error) end
                else
                  pump()
                end
              end)
            end
          end

          pump()
        end)
      end

      local function stop_timer(buf)
        local t = buf_timers[buf]
        if t then
          pcall(function()
            t:stop()
            t:close()
          end)
          buf_timers[buf] = nil
        end
      end

      local function schedule_check(buf)
        if not vim.api.nvim_buf_is_valid(buf) or not vim.b[buf].lt_enabled then return end
        stop_timer(buf)
        local t = vim.uv.new_timer()
        buf_timers[buf] = t
        t:start(DEBOUNCE_MS, 0, vim.schedule_wrap(function()
          stop_timer(buf)
          if vim.api.nvim_buf_is_valid(buf) and vim.b[buf].lt_enabled then
            M.check(buf, { silent = true })
          end
        end))
      end

      function M.attach(buf, opts)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
        opts = opts or {}
        if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then return end
        if vim.b[buf].lt_mode == nil then
          vim.b[buf].lt_mode = "auto"
        end
        vim.b[buf].lt_enabled = true
        M.check(buf, { silent = opts.silent })
      end

      function M.detach(buf)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
        if not vim.api.nvim_buf_is_valid(buf) then return end
        vim.b[buf].lt_enabled = false
        buf_gen[buf] = (buf_gen[buf] or 0) + 1
        buf_inflight[buf] = false
        stop_timer(buf)
        vim.diagnostic.reset(ns, buf)
      end

      function M.toggle(buf)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
        if vim.b[buf].lt_enabled then
          M.detach(buf)
          vim.notify("LanguageTool: OFF (buffer)", vim.log.levels.WARN)
        else
          M.attach(buf)
          vim.notify("LanguageTool: ON (" .. (vim.b[buf].lt_mode or "auto") .. ")", vim.log.levels.INFO)
        end
      end

      -- Find diagnostic under cursor (or nearest on current line)
      local function get_diag_at_cursor(buf)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
        local pos = vim.api.nvim_win_get_cursor(0)
        local lnum = pos[1] - 1
        local col = pos[2]
        local diags = vim.diagnostic.get(buf, { namespace = ns, lnum = lnum })
        if #diags == 0 then return nil end

        for _, d in ipairs(diags) do
          if col >= d.col and col <= d.end_col then
            return d
          end
        end

        -- Fallback: nearest diagnostic on the same line
        table.sort(diags, function(a, b)
          return math.abs(a.col - col) < math.abs(b.col - col)
        end)
        return diags[1]
      end

      local function apply_replacement(buf, diag, repl)
        local line = vim.api.nvim_buf_get_lines(buf, diag.lnum, diag.lnum + 1, false)[1]
        if not line then return false end
        local meta = diag.user_data and diag.user_data.lt
        if meta and meta.orig then
          local current = line:sub(diag.col + 1, diag.end_col)
          if current ~= meta.orig then
            return false
          end
        end
        vim.api.nvim_buf_set_text(buf, diag.lnum, diag.col, diag.lnum, diag.end_col, { repl })
        return true
      end

      -- Open interactive fix picker for diagnostic under cursor
      function M.fix_under_cursor(buf, on_finished)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
        local diag = get_diag_at_cursor(buf)
        if not diag then
          if not on_finished then
            vim.notify("LanguageTool: no issue on this line", vim.log.levels.INFO)
          else
            on_finished("none")
          end
          return
        end

        local meta = diag.user_data and diag.user_data.lt
        if not meta then return end

        local items = {}
        local seen = {}
        if meta.safe_accent then
          seen[meta.safe_accent] = true
          table.insert(items, {
            kind = "replace",
            value = meta.safe_accent,
            label = meta.safe_accent .. "  (accent)",
          })
        end
        for _, r in ipairs(meta.replacements or {}) do
          if not seen[r] and #items < 10 then
            seen[r] = true
            table.insert(items, {
              kind = "replace",
              value = r,
              label = r,
            })
          end
        end

        if on_finished then
          table.insert(items, { kind = "skip", label = "󰒭 Skip (next issue)" })
        end
        table.insert(items, { kind = "ignore_buf", label = '󰈉 Ignore "' .. meta.orig .. '" (this buffer)' })
        table.insert(items, { kind = "add_dict", label = '󰓅 Add "' .. meta.orig .. '" to personal dictionary' })
        table.insert(items, { kind = "ignore_rule", label = "󰂭 Ignore rule (" .. meta.rule_id .. ") this session" })

        vim.ui.select(items, {
          prompt = string.format('󰗊 "%s" — %s', meta.orig, meta.message),
          format_item = function(item) return item.label end,
        }, function(choice)
          if not choice then
            if on_finished then on_finished("cancel") end
            return
          end

          if choice.kind == "replace" then
            apply_replacement(buf, diag, choice.value)
            if not on_finished then
              M.check(buf, { silent = true })
            else
              on_finished("replaced", #choice.value - #meta.orig)
            end
          elseif choice.kind == "ignore_buf" then
            buf_ignored_words[buf] = buf_ignored_words[buf] or {}
            buf_ignored_words[buf][meta.orig:lower()] = true
            if not on_finished then
              M.check(buf, { silent = true })
            else
              on_finished("ignored_word", meta.orig:lower())
            end
          elseif choice.kind == "add_dict" then
            add_to_dict(meta.orig)
            vim.notify('LanguageTool: added "' .. meta.orig .. '" to dictionary', vim.log.levels.INFO)
            if not on_finished then
              M.check(buf, { silent = true })
            else
              on_finished("ignored_word", meta.orig:lower())
            end
          elseif choice.kind == "ignore_rule" then
            ignored_rules[meta.rule_id] = true
            vim.notify("LanguageTool: ignored rule " .. meta.rule_id, vim.log.levels.INFO)
            if not on_finished then
              M.check(buf, { silent = true })
            else
              on_finished("ignored_rule", meta.rule_id)
            end
          elseif choice.kind == "skip" then
            if on_finished then on_finished("skip") end
          end
        end)
      end

      -- Instant apply #1 suggestion (prefers safe accent) under cursor
      function M.quick_fix(buf)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
        local diag = get_diag_at_cursor(buf)
        if not diag then
          vim.notify("LanguageTool: no issue on this line", vim.log.levels.INFO)
          return
        end
        local meta = diag.user_data and diag.user_data.lt
        local repl = meta and (meta.safe_accent or (meta.replacements and meta.replacements[1]))
        if not repl then
          vim.notify("LanguageTool: no replacement suggestion for this issue", vim.log.levels.WARN)
          return
        end
        if apply_replacement(buf, diag, repl) then
          vim.notify(string.format('LT: "%s" → "%s"', meta.orig, repl), vim.log.levels.INFO)
          M.check(buf, { silent = true })
        end
      end

      -- One-command safe French accent auto-adder (single undo step!)
      function M.apply_accents(buf, line1, line2)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()
        local l_start = (line1 and line1 > 0) and (line1 - 1) or 0
        local l_end = (line2 and line2 > 0) and (line2 - 1) or (vim.api.nvim_buf_line_count(buf) - 1)

        local function run_pass()
          if not vim.api.nvim_buf_is_valid(buf) then return end
          local diags = vim.diagnostic.get(buf, { namespace = ns })
          local edits = {}
          local remaining = 0

          for _, d in ipairs(diags) do
            if d.lnum >= l_start and d.lnum <= l_end then
              local meta = d.user_data and d.user_data.lt
              if meta and meta.safe_accent then
                table.insert(edits, {
                  lnum = d.lnum,
                  col = d.col,
                  end_col = d.end_col,
                  orig = meta.orig,
                  repl = meta.safe_accent,
                })
              else
                remaining = remaining + 1
              end
            end
          end

          if #edits == 0 then
            vim.notify(
              string.format("LTAccents: no safe accent fixes found (%d other diagnostics)", remaining),
              vim.log.levels.INFO
            )
            return
          end

          -- Apply bottom-to-top, right-to-left so byte offsets never shift
          table.sort(edits, function(a, b)
            if a.lnum ~= b.lnum then return a.lnum > b.lnum end
            return a.col > b.col
          end)

          local applied = 0
          local last_lnum, last_col = nil, nil
          for _, ed in ipairs(edits) do
            -- Guard against overlapping ranges on the same line
            if not (ed.lnum == last_lnum and ed.end_col > last_col) then
              local line = vim.api.nvim_buf_get_lines(buf, ed.lnum, ed.lnum + 1, false)[1]
              if line and line:sub(ed.col + 1, ed.end_col) == ed.orig then
                vim.api.nvim_buf_set_text(buf, ed.lnum, ed.col, ed.lnum, ed.end_col, { ed.repl })
                applied = applied + 1
                last_lnum = ed.lnum
                last_col = ed.col
              end
            end
          end

          vim.notify(
            string.format("LTAccents: added %d accent%s (%d other issues left)", applied, applied == 1 and "" or "s", remaining),
            vim.log.levels.INFO
          )
          M.check(buf, { silent = true })
        end

        -- Always run a fresh check first (cache makes unchanged lines 0ms!) so accents are up-to-date
        M.check(buf, {
          on_done = function(ok)
            if ok then run_pass() end
          end,
        })
      end

      -- Interactive review walkthrough across all diagnostics in buffer
      function M.review(buf)
        buf = (buf and buf ~= 0) and buf or vim.api.nvim_get_current_buf()

        local function start_loop()
          local diags = vim.diagnostic.get(buf, { namespace = ns })
          if #diags == 0 then
            vim.notify("LanguageTool: buffer is clean!", vim.log.levels.INFO)
            return
          end

          table.sort(diags, function(a, b)
            if a.lnum ~= b.lnum then return a.lnum < b.lnum end
            return a.col < b.col
          end)

          local idx = 1
          local fixed = 0

          local function step()
            if not vim.api.nvim_buf_is_valid(buf) or idx > #diags then
              vim.notify(string.format("LTReview: done (%d fix%s applied)", fixed, fixed == 1 and "" or "es"), vim.log.levels.INFO)
              M.check(buf, { silent = true })
              return
            end

            local d = diags[idx]
            idx = idx + 1

            -- Keep cursor on this diagnostic and center
            pcall(vim.api.nvim_win_set_cursor, 0, { d.lnum + 1, d.col })
            vim.cmd("normal! zz")

            -- Temporarily publish just remaining diags so get_diag_at_cursor finds exact updated offset
            vim.diagnostic.set(ns, buf, vim.list_slice(diags, idx - 1))

            M.fix_under_cursor(buf, function(action, delta)
              if action == "cancel" then
                vim.notify(string.format("LTReview: stopped (%d fix%s applied)", fixed, fixed == 1 and "" or "es"), vim.log.levels.INFO)
                M.check(buf, { silent = true })
                return
              end
              if action == "replaced" then
                fixed = fixed + 1
                if delta and delta ~= 0 then
                  for j = idx, #diags do
                    if diags[j].lnum == d.lnum then
                      diags[j].col = diags[j].col + delta
                      diags[j].end_col = diags[j].end_col + delta
                    end
                  end
                end
              elseif action == "ignored_word" and delta then
                local kept = {}
                for j = 1, #diags do
                  local m = diags[j].user_data and diags[j].user_data.lt
                  if j < idx or not (m and m.orig and m.orig:lower() == delta) then
                    table.insert(kept, diags[j])
                  end
                end
                diags = kept
              elseif action == "ignored_rule" and delta then
                local kept = {}
                for j = 1, #diags do
                  local m = diags[j].user_data and diags[j].user_data.lt
                  if j < idx or not (m and m.rule_id == delta) then
                    table.insert(kept, diags[j])
                  end
                end
                diags = kept
              end
              vim.schedule(step)
            end)
          end

          step()
        end

        M.check(buf, {
          on_done = function(ok)
            if ok then start_loop() end
          end,
        })
      end

      -- Switch per-buffer language mode
      function M.select_mode(mode_arg)
        local buf = vim.api.nvim_get_current_buf()
        local function apply_mode(m)
          if not m then return end
          vim.b[buf].lt_mode = m
          vim.b[buf].lt_enabled = true
          vim.notify("LanguageTool mode: " .. m, vim.log.levels.INFO)
          M.check(buf)
        end

        if mode_arg and mode_arg ~= "" then
          local m = mode_arg
          if m == "fr" then m = "fr-CA"
          elseif m == "en" then m = "en-US" end
          apply_mode(m)
          return
        end

        vim.ui.select(
          {
            { id = "auto",  label = "auto  — Bilingual FR (Canada) + EN (US)" },
            { id = "fr-CA", label = "fr-CA — Force French (Canada)" },
            { id = "en-US", label = "en-US — Force English (US)" },
          },
          {
            prompt = "󰗊 LanguageTool Mode:",
            format_item = function(item) return item.label end,
          },
          function(choice)
            if choice then apply_mode(choice.id) end
          end
        )
      end

      -- Add word under cursor (or current diagnostic word) to persistent personal dictionary
      function M.ignore_word_under_cursor()
        local buf = vim.api.nvim_get_current_buf()
        local diag = get_diag_at_cursor(buf)
        local word = (diag and diag.user_data and diag.user_data.lt and diag.user_data.lt.orig)
          or vim.fn.expand("<cword>")
        if not word or vim.trim(word) == "" then return end
        add_to_dict(word)
        vim.notify('LanguageTool: added "' .. word .. '" to personal dictionary', vim.log.levels.INFO)
        M.check(buf, { silent = true })
      end

      -- Lualine status helper
      function M.status()
        local buf = vim.api.nvim_get_current_buf()
        if not vim.b[buf].lt_enabled then return "" end
        local mode = vim.b[buf].lt_mode or "auto"
        if buf_inflight[buf] then
          return "󰗊 LT:" .. mode .. "…"
        end
        local count = #vim.diagnostic.get(buf, { namespace = ns })
        if count == 0 then
          return "󰗊 LT:" .. mode .. " ✓"
        end
        return string.format("󰗊 LT:%s (%d)", mode, count)
      end

      function M.is_checking()
        return buf_inflight[vim.api.nvim_get_current_buf()] == true
      end

      -- Autocmds for live debounced checking & save checking when LT is enabled on a buffer
      local grp = vim.api.nvim_create_augroup("DynaLanguageTool", { clear = true })

      vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
        group = grp,
        callback = function(ev)
          if vim.b[ev.buf].lt_enabled then
            schedule_check(ev.buf)
          end
        end,
      })

      vim.api.nvim_create_autocmd("BufWritePost", {
        group = grp,
        callback = function(ev)
          if vim.b[ev.buf].lt_enabled then
            stop_timer(ev.buf)
            M.check(ev.buf, { silent = true })
          end
        end,
      })

      vim.api.nvim_create_autocmd("BufWipeout", {
        group = grp,
        callback = function(ev)
          stop_timer(ev.buf)
          buf_gen[ev.buf] = nil
          buf_inflight[ev.buf] = nil
          buf_ignored_words[ev.buf] = nil
        end,
      })

      -- User commands
      vim.api.nvim_create_user_command("LTCheck", function()
        local buf = vim.api.nvim_get_current_buf()
        vim.b[buf].lt_enabled = true
        M.check(buf, { force = true })
      end, { desc = "Run LanguageTool check on current buffer" })

      vim.api.nvim_create_user_command("LTFix", function()
        M.fix_under_cursor(0)
      end, { desc = "Pick LanguageTool replacement for issue under cursor" })

      vim.api.nvim_create_user_command("LTQuickFix", function()
        M.quick_fix(0)
      end, { desc = "Immediately apply top LanguageTool suggestion under cursor" })

      vim.api.nvim_create_user_command("LTAccents", function(args)
        M.apply_accents(0, args.line1, args.line2)
      end, { range = "%", desc = "Auto-add safe French accents via LanguageTool" })

      vim.api.nvim_create_user_command("LTReview", function()
        M.review(0)
      end, { desc = "Interactive LanguageTool walkthrough across buffer" })

      vim.api.nvim_create_user_command("LTMode", function(args)
        M.select_mode(args.args)
      end, {
        nargs = "?",
        complete = function() return { "auto", "fr-CA", "en-US" } end,
        desc = "Switch LanguageTool language mode (auto / fr-CA / en-US)",
      })

      vim.api.nvim_create_user_command("LTIgnore", function()
        M.ignore_word_under_cursor()
      end, { desc = "Add word under cursor to LanguageTool dictionary" })

      vim.api.nvim_create_user_command("LTToggle", function()
        M.toggle(0)
      end, { desc = "Toggle LanguageTool on current buffer" })
    end
  '';
}
