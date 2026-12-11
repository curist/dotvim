-- Tiny dependency-free test harness so the specs can run with
-- `nvim --headless -l tests/run.lua` (or `make test`) and no plugins.
local M = {}

local tests = {}

function M.test(name, fn)
  tests[#tests + 1] = { name = name, fn = fn }
end

local function repr(value)
  if type(value) == 'string' then
    return string.format('%q', value)
  end
  return vim.inspect(value)
end

function M.eq(expected, actual, message)
  if not vim.deep_equal(expected, actual) then
    error(
      string.format(
        '%sexpected %s, got %s',
        message and (message .. ': ') or '',
        repr(expected),
        repr(actual)
      ),
      2
    )
  end
end

function M.ok(value, message)
  if not value then
    error(message or 'expected a truthy value', 2)
  end
end

--- Asserts that fn() raises, so a guard can be pinned by a test.
function M.fails(fn, message)
  if pcall(fn) then
    error((message or 'expected an error') .. ', but the call succeeded', 2)
  end
end

function M.run()
  local failed = 0
  for _, case in ipairs(tests) do
    local ok, err = xpcall(case.fn, function(e)
      return tostring(e) .. '\n' .. debug.traceback('', 2)
    end)
    if ok then
      io.write('PASS  ' .. case.name .. '\n')
    else
      failed = failed + 1
      io.write('FAIL  ' .. case.name .. '\n' .. tostring(err) .. '\n\n')
    end
  end
  io.write(
    string.format('\n%d passed, %d failed, %d total\n', #tests - failed, failed, #tests)
  )
  return failed == 0
end

return M
