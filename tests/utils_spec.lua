local t = require('harness')
local utils = require('dot.utils')

-- lua/dot/utils.lua is pure collection plumbing, so it needs no editor state.

t.test('each visits every value with its index', function()
  local seen = {}
  utils.each({ 'a', 'b' }, function(v, i)
    seen[#seen + 1] = { i, v }
  end)
  t.eq({ { 1, 'a' }, { 2, 'b' } }, seen)
end)

t.test('each ignores empty collections', function()
  local calls = 0
  utils.each({}, function()
    calls = calls + 1
  end)
  t.eq(0, calls)
end)

t.test('map keeps positions and passes indexes', function()
  t.eq({ '1a', '2b' }, utils.map({ 'a', 'b' }, function(v, i)
    return i .. v
  end))
end)

t.test('mapf returns functions that apply the callback lazily', function()
  local fns = utils.mapf({ 'a', 'b' }, function(v, i)
    return i .. v
  end)
  t.eq({ '1a', '2b' }, { fns[1](), fns[2]() })
end)

t.test('range with one argument counts up from 1', function()
  t.eq({ 1, 2, 3 }, utils.toarray(utils.range(3)))
end)

t.test('range with two arguments starts where asked', function()
  t.eq({ 2, 3, 4 }, utils.toarray(utils.range(2, 4)))
end)

t.test('range with three arguments steps', function()
  t.eq({ 1, 3, 5 }, utils.toarray(utils.range(1, 5, 2)))
end)

t.test('range counts down with a negative step', function()
  t.eq({ 5, 4, 3, 2 }, utils.toarray(utils.range(5, 2, -1)))
end)

t.test('range yields an empty iterator when start is past stop', function()
  t.eq({}, utils.toarray(utils.range(3, 1)))
end)

t.test('range rejects a zero step instead of looping forever', function()
  t.fails(function()
    utils.range(1, 5, 0)()
  end)
end)

t.test('range requires an argument', function()
  t.fails(function()
    utils.range()
  end)
end)

t.test('toarray collects the first value of a generic-for triple', function()
  t.eq({ 1, 2 }, utils.toarray(ipairs({ 'a', 'b' })))
end)

t.test('filter keeps values matching the predicate', function()
  t.eq({ 2, 4 }, utils.filter({ 1, 2, 3, 4 }, function(v)
    return v % 2 == 0
  end))
end)

t.test('filter passes the index to the predicate', function()
  t.eq({ 'a' }, utils.filter({ 'a', 'b' }, function(_, i)
    return i == 1
  end))
end)

t.test('reduce folds with an initial value', function()
  t.eq(10, utils.reduce({ 1, 2, 3 }, function(acc, v)
    return acc + v
  end, 4))
end)

t.test('reduce folds from the first element without one', function()
  t.eq(6, utils.reduce({ 1, 2, 3 }, function(acc, v)
    return acc + v
  end))
end)

t.test('reduce keeps a false initial value', function()
  t.eq(false, utils.reduce({ true }, function(acc, v)
    return acc and v
  end, false))
end)

t.test('reduce of an empty collection without a seed is nil', function()
  t.eq(nil, utils.reduce({}, function(acc, v)
    return acc + v
  end))
end)

t.test('concat joins two collections without touching them', function()
  local a, b = { 1, 2 }, { 3 }
  t.eq({ 1, 2, 3 }, utils.concat(a, b))
  t.eq({ 1, 2 }, a)
  t.eq({ 3 }, b)
end)

t.test('some reports a match', function()
  t.eq(true, utils.some({ 1, 2, 3 }, function(v)
    return v == 2
  end))
end)

t.test('some reports no match on an empty collection', function()
  t.eq(false, utils.some({}, function()
    return true
  end))
end)

t.test('pipe applies the functions left to right', function()
  local piped = utils.pipe({
    function(s)
      return s .. 'b'
    end,
    function(s)
      return s .. 'c'
    end,
  })
  t.eq('abc', piped('a'))
end)

t.test('pipe without functions is the identity', function()
  t.eq('a', utils.pipe({})('a'))
end)

t.test('take keeps the first n values', function()
  t.eq({ 1, 2 }, utils.take({ 1, 2, 3 }, 2))
end)

t.test('take clamps to the collection length', function()
  t.eq({ 1, 2 }, utils.take({ 1, 2 }, 5))
end)

t.test('take 0 is empty', function()
  t.eq({}, utils.take({ 1, 2 }, 0))
end)

t.test('drop removes the first n values', function()
  t.eq({ 3 }, utils.drop({ 1, 2, 3 }, 2))
end)

t.test('drop clamps to the collection length', function()
  t.eq({}, utils.drop({ 1, 2 }, 5))
end)

t.test('chunks splits into fixed size groups', function()
  t.eq({ { 1, 2 }, { 3, 4 } }, utils.chunks({ 1, 2, 3, 4 }, 2))
end)

t.test('chunks keeps the trailing partial group', function()
  t.eq({ { 1, 2 }, { 3 } }, utils.chunks({ 1, 2, 3 }, 2))
end)

t.test('chunks of an empty collection is empty', function()
  t.eq({}, utils.chunks({}, 3))
end)

t.test('chunks rejects a non-positive size instead of looping forever', function()
  t.fails(function()
    utils.chunks({ 1, 2 }, 0)
  end)
end)

t.test('keys returns the keys of a table, in any order', function()
  local keys = utils.keys({ a = 1, b = 2 })
  table.sort(keys)
  t.eq({ 'a', 'b' }, keys)
end)

t.test('bind prepends arguments', function()
  local f = utils.bind(function(a, b, c)
    return a .. b .. c
  end, 'a')
  t.eq('abc', f('b', 'c'))
end)

t.test('bind keeps several bound arguments in order', function()
  local f = utils.bind(function(a, b, c)
    return a .. b .. c
  end, 'a', 'b')
  t.eq('abc', f('c'))
end)

t.test('rbind appends arguments', function()
  local f = utils.rbind(function(a, b, c)
    return a .. b .. c
  end, 'c')
  t.eq('abc', f('a', 'b'))
end)

t.test('rbind keeps several bound arguments in order', function()
  local f = utils.rbind(function(a, b, c)
    return a .. b .. c
  end, 'b', 'c')
  t.eq('abc', f('a'))
end)

local function in_coroutine(fn)
  local co = coroutine.create(fn)
  local ok, err = coroutine.resume(co)
  return co, ok and co or err
end

t.test('async_wrap returns the result when the callback fires synchronously', function()
  local wrapped = utils.async_wrap(function(a, cb)
    cb(a + 1, a * 2)
  end)
  local results
  local co, err = in_coroutine(function()
    results = { wrapped(1) }
  end)
  t.ok(coroutine.status(co) == 'dead', err)
  t.eq({ 2, 2 }, results)
end)

t.test('async_wrap yields until a deferred callback fires', function()
  local cb
  local wrapped = utils.async_wrap(function(a, callback)
    cb = callback
    return a
  end)
  local results
  local co = assert((in_coroutine(function()
    results = { wrapped('a') }
  end)))
  t.eq('suspended', coroutine.status(co))
  cb('later', 7)
  t.eq('dead', coroutine.status(co))
  t.eq({ 'later', 7 }, results)
end)

t.test('rasync_wrap passes the callback first and returns sync results', function()
  local wrapped = utils.rasync_wrap(function(cb, a)
    cb(a .. '!')
  end)
  local results
  in_coroutine(function()
    results = { wrapped('a') }
  end)
  t.eq({ 'a!' }, results)
end)

t.test('rasync_wrap yields until a deferred callback fires', function()
  local cb
  local wrapped = utils.rasync_wrap(function(callback, a)
    cb = callback
    return a
  end)
  local results
  local co = assert((in_coroutine(function()
    results = { wrapped('a') }
  end)))
  t.eq('suspended', coroutine.status(co))
  cb('later')
  t.eq('dead', coroutine.status(co))
  t.eq({ 'later' }, results)
end)

t.test('chars splits a string into bytes', function()
  t.eq({ 'a', 'b' }, utils.chars('ab'))
end)

t.test('chars of an empty string is empty', function()
  t.eq({}, utils.chars(''))
end)

t.test('getlines reads a file into an array', function()
  local file = vim.fn.tempname()
  vim.fn.writefile({ 'one', 'two' }, file)
  local lines = utils.getlines(file)
  os.remove(file)
  t.eq({ 'one', 'two' }, lines)
end)
