local lu = require("test.luaunit")

local indoc = require("lib.utils.indoc").indoc

TestIndoc = {}

function TestIndoc.test_basic()
  local input = [[
    Lorem ipsum
      dolor sit
        amet
  ]]

  local expected = [[Lorem ipsum
  dolor sit
    amet]]

  lu.assertEquals(indoc(input), expected)
end
