-- taken from the .rdata file in MinecraftStoryMode.exe around line 73

local set = {}

-- Project
set = CreateSetDescription("Project")
set.logicalDestination = "<>"
set.priority = -8888
set.localDir = ResourceGetURLAsLocal("logical:<Tool Project Dir>/") .. "GameData/"
set.enableMode = "constant"
set.localDirExclude = {"_dev/", "Localized/" }
RegisterSetDescription(set)

-- Project Dev
set = CreateDevSetDescriptionFromBaseSet(set)
RegisterSetDescription(set)
        local set = {}

-- Project
set = CreateSetDescription("Project")
set.logicalDestination = "<>"
set.priority = -8888
set.localDir = ResourceGetURLAsLocal("logical:<Tool Project Dir>/") .. "_Project/"
set.enableMode = "constant"
RegisterSetDescription(set)

-- Project Dev
set = CreateDevSetDescriptionFromBaseSet(set)
RegisterSetDescription(set)
       local set = {}
-- Engine Lua
set = CreateSetDescription("Engine Lua")
set.logicalDestination = "<>"
set.priority = -9989
if ResourceExists("logical:<Tool DLL>/9004") then
	set.localDir = nil
	set.gameDataArchives = {"logical:<Tool DLL>/9004"}
else
	set.localDir =  ResourceGetURLAsLocal("logical:<Engine Dir>/") .. "EngineLua/"
end
set.enableMode = "constant"
RegisterSetDescription(set)

-- Shaders
set = CreateSetDescription("Shaders")
set.logicalDestination = "<>"
set.priority = -9979
set.descriptionPriority = 1000 -- we always want to use tool shaders, even when running from packs
if ResourceExists("logical:<Tool DLL>/9003") then
	set.localDir = nil
	set.gameDataArchives = {"logical:<Tool DLL>/9003"}
else
	set.localDir =  ResourceGetURLAsLocal("logical:<Engine Dir>/") .. "Shaders/"
	set.localDirExclude= {"Logs/"}
end
set.enableMode = "constant"
RegisterSetDescription(set)

-- Tool
set = CreateSetDescription("Tool")
set.logicalDestination = "<>"
set.priority = -9999
set.descriptionPriority = 1000
set.localDir =  ResourceGetURLAsLocal("logical:<Tool Dir>/")
set.localDirExclude = {"working/", "Undo/", "ShadersPC/", "Wizard/", "Packaging/"}
set.enableMode = "constant"
RegisterSetDescription(set)      

_resourceRegistry = {}                                        

function AssembleResourcesStart()
end

function AssembleResourcesEnd()
end

-- Backwards Compatibility - Remove
function UnRegisterResourceDescription(name)
	UnRegisterResourceLocationConfiguration(name)
end

function CreateSetDescription(name)
	return CreateResourceLocationConfiguration(name)
end

function CreateDevSetDescriptionFromBaseSet(name)
	return CreateDevConfigFromBaseConfig(name)
end

function RegisterSetDescription(name)
	RegisterResourceLocationConfiguration(name)
end




function RegisterDescriptionWithResourceAssembler(set)
	print("Using legacy description file '" .. _currentDirectory .. _currentFile .. "'. Please remove and update _Project directory")
end     

-- Main functions

function UnRegisterResourceLocationConfiguration(name)
	if name and name ~= "" and _resourceRegistry.name then
		_resourceRegistry.name = nil
	end
end    


function CreateResourceLocationConfiguration(name)
	if not name or name == "" then
		print("cannot create set descriptions, missing name")
	end
	local set = {}
	set.name = name
	set.setName = name	
	set.descriptionFilenameOverride = nil	
	set.logicalName = "<" .. name .. ">"
	set.logicalDestination = nil
	set.priority = 0
	set.localDir = _currentDirectory
	set.enableMode = "bootable"
	set.version = "trunk"
	set.descriptionPriority = 0	
	
	set.gameDataName = name .. " Game Data"	
	set.gameDataPriority = 0
	set.gameDataEnableMode = "constant"
	set.localDirIncludeBase = true
	set.localDirRecurse = true
	set.localDirIncludeOnly = nil
	set.localDirExclude	= {"_dev/"} 
	set.gameDataArchives = {}
	
	return set
end      

function CreateDevConfigFromBaseConfig(baseSet)	
	local set = CreateSetDescription(baseSet.name .. " Dev")
	set.setName = "Dev"
	set.logicalDestination = nil
	set.priority = -9999
	set.enableMode = "localization"	
	set.gameDataName = "Dev"
	set.gameDataEnableMode = "localization"
	set.logicalName = baseSet.logicalName
	set.localDir = baseSet.localDir
	set.localDirIncludeBase = false
	set.localDirIncludeOnly = {"_dev/"}
	set.localDirExclude = nil	
	return set
end

function RegisterResourceLocationConfiguration(set)
	local name = set.name
	if name and name ~= "" then	
		-- If in registration mode, regiser the collection with the assembly code
		if rawget(_G, "_registerCollections") then		
			-- Capture in our resource set registery
			local registryEntry = _resourceRegistry[name]
			if not registryEntry or registryEntry.descriptionPriority < set.descriptionPriority then
				_resourceRegistry[name] = set		
				--Print("Registered set " .. name)
			else			
				Print("Cannot apply set " .. name .. " from " .. _currentDirectory .. _currentFile .. " at priority " .. set.priority )
				Print("The existing resource set from " .. registryEntry.localDir .. " is applied at higher priority " .. registryEntry.priority  )						
			end
		end
	end
end     

function AssembleResources()    
	-- Run start for any overrides
	AssembleResourcesStart()
	
	-- Apply all at the end for dependencies
	local autoapplylist = {}
	
	for name, set in pairs(_resourceRegistry) do			
		--Print("Assembling entry " .. name)
										
		-- Created named destination which maps into main	
		ResourceCreateLogicalLocation( set.logicalName  )

		-- Create the set used for mapping this data		
		local hasMainSet = true		
		if set.enableMode == "constant" then
			ResourceSetCreate(set.setName, set.priority, false, false, false)
		elseif set.enableMode == "bootable" then
			ResourceSetCreate(set.setName, set.priority, true, true, false)
		elseif set.enableMode == "localization" then
			ResourceSetCreate(set.setName, set.priority, true, false, true)
		else
			hasMainSet = false
		end
		
		-- Create the main set and map this logical location to the parent if specified
		if hasMainSet and set.logicalDestination and set.logicalDestination ~= "" then							
			ResourceSetMapLocation(set.setName, set.logicalDestination, set.logicalName)
		end
			
		local logicalBaseDir = set.logicalName .. "/"
		
		-- Attempt to create a map for the base directory children				
		if set.gameDataEnableMode == "bootable" then
			ResourceSetCreate(set.gameDataName, set.gameDataPriority, true, true, false)							
		elseif set.gameDataEnableMode == "localization" then
			ResourceSetCreate(set.gameDataName, set.gameDataPriority, true, false, true)							
		else
			-- constant and other cases
			ResourceSetCreate(set.gameDataName, set.gameDataPriority, false, false, false)							
		end
		
		local function ProcessArchives()		
			-- Attempt to create a map for archives
			if set.gameDataArchives and #set.gameDataArchives ~= 0 then					
				-- Mount the archives into the logical	
				for i,archiveName in ipairs(set.gameDataArchives) do
					local location = ResourceResolveAddressToConcreteLocationID(archiveName)
					local resource = ResourceAddressGetResourceName(archiveName)
					if location and location ~= "" then
						local archiveID = location .. resource .. "/"				
						local cacheMode = "none"
						if string.find(string.lower(resource),"_mem") then
							cacheMode = "mem"
						elseif string.find(string.lower(resource),"_sync") then
							cacheMode = "hddsync"
						elseif not string.find(string.lower(resource),"_disc") then
							cacheMode = "hdd"
						end
						ResourceCreateConcreteArchiveLocation(archiveID,resource,location,cacheMode)
						ResourceSetMapLocation(set.gameDataName, set.logicalName, archiveID)
					end
				end		
			end
		end
		
		local function ProcessDir()			
			if set.localDir then
				-- Mount directories
				local function ProcessDir(strPath)		
					local function endswith(String,End)
						return End=='' or string.sub(String,-string.len(End))==End
					end				
					local excludeFromSet = false
					local doNotRecurse = false
					
					-- If we have an include list, only include those and their subdirectories					
					local thisDirIncludeOnly = false	
					if set.localDirIncludeOnly then	
						excludeFromSet = true
						for i,include in pairs( set.localDirIncludeOnly ) do
							if endswith(string.lower(strPath),string.lower("/" .. include)) then
								thisDirIncludeOnly = true
								excludeFromSet = false
							end
						end
					end
					
					-- Now check the exclude list
					if set.localDirExclude then	
						for i,excludes in pairs( set.localDirExclude ) do
							if endswith(string.lower(strPath),string.lower("/" .. excludes)) then
								excludeFromSet = true
								doNotRecurse = true
							end
						end
					end			
					
					local logicalPath = string.gsub(strPath,set.localDir, logicalBaseDir )
					
					-- Now check if this is a basename
					if logicalPath == logicalBaseDir and not set.localDirIncludeBase then
						excludeFromSet = true
					end

					if not excludeFromSet then 
						if ResourceCreateConcreteDirectoryLocation(logicalPath,strPath) then						
							ResourceSetMapLocation(set.gameDataName, set.logicalName, logicalPath)
						else
							print("Attempting to create concrete location " .. logicalPath .. " from directory " .. strPath .. " but it already has been defined.  Ignoring this assignment. Please fix!")
						end
					end
					
					-- Recursive - only in tool for now
					if IsToolBuildRaw() and set.localDirRecurse and not doNotRecurse then						
						-- Include all children of an included directory implicitly by removing the include filter for children.
						local saved_localDirIncludeOnly = nil
						if thisDirIncludeOnly and set.includeOnlyRecurses then
							saved_localDirIncludeOnly = set.localDirIncludeOnly
							set.localDirIncludeOnly = nil
						end
						local dirs = {}
						local curDir = DirectoryFindFirst("*", strPath)
						while curDir do
							table.insert(dirs,curDir)
							curDir = DirectoryFindNext("*")
						end
						for i,dir in ipairs(dirs) do
							ProcessDir(dir)
						end
						-- Revert to previous setting if we've preserved the local directory.
						if thisDirIncludeOnly and set.includeOnlyRecurses then
							set.localDirIncludeOnly = saved_localDirIncludeOnly
						end
					end					
				end				
				-- Handle directory			
				if set.localDir and set.localDir ~= "" then
					ProcessDir(set.localDir)		
				end
			end		
		end
		
		-- Different in tool then regular
		if IsToolBuild() then
			ProcessArchives()					
			ProcessDir()
		else
			ProcessDir()
			ProcessArchives()					
		end
		
		
		-- always autoapply	in non tool		
		-- otherwise, only apply 
		if not IsToolBuild() or not set.version or set.version == "trunk" then		
			table.insert(autoapplylist,set.gameDataName)		
				
			if hasMainSet and set.enableMode == "constant" then
				table.insert(autoapplylist,set.setName)			
			end		
		end
		
		-- Let the engine know about it
		RegisterResourceDescriptionWithEngine( set )
	end
	

	
	
	-- Do this after for any dependencies
	for i,setName in ipairs(autoapplylist) do
		ResourceSetEnable(setName)
	end

	AssembleResourcesEnd()
end    