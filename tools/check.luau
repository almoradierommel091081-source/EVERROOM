--[[
	tools/check.luau
	Syntax-check every Luau source file in the project with Lune.

	Run:  lune run tools/check.luau src
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local root = process.args[1] or "src"

local function walk(dir, out)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			walk(path, out)
		elseif path:match("%.lua$") then
			table.insert(out, path)
		end
	end
end

local files = {}
walk(root, files)
table.sort(files)

local failed = 0
for _, path in ipairs(files) do
	local source = fs.readFile(path)
	local ok, bytecode, err = pcall(luau.compile, source)
	if not ok then
		failed = failed + 1
		print("ERROR (exception): " .. path .. " -> " .. tostring(bytecode))
	elseif not bytecode then
		failed = failed + 1
		print("SYNTAX ERROR: " .. path .. " -> " .. tostring(err))
	else
		print("ok: " .. path)
	end
end

print(string.format("\nChecked %d files, %d failed.", #files, failed))
if failed > 0 then
	process.exit(1)
end
