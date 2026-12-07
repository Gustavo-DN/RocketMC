local out = fs.open("methods.txt", "w")
local names = peripheral.getNames()
table.sort(names)
for _, n in ipairs(names) do
  local methods = peripheral.getMethods(n) or {}
  table.sort(methods)
  out.writeLine(n .. " (" .. table.concat({ peripheral.getType(n) }, ",") .. ")")
  out.writeLine("  " .. table.concat(methods, " "))
  print(n .. ": " .. #methods .. " methods")
end
out.close()
print("Saved to methods.txt")
