"
I am the workbench agent: the Claude Code a user opens from the workbench to control its work sessions through the workbench MCP tools.

I run in my own folder ({{gtMethod:GtLWorkbench>>#workbenchAgentFolder}}), whose .mcp.json points at the port of the workbench MCP tools server ({{gtClass:GtLWorkbenchMcpToolsService}}). I take my agent, environment and terminal from the first profile with Claude Code ({{gtMethod:GtLWorkbenchProfile>>#isForWorkbenchAgent}}), and start in a terminal from a wrapper script ({{gtClass:GtLAgentWrapperScript}}), as a work session's agent does, whatever the Preferred run mode, with the memory Claude Code keys on my folder, whatever the Claude Code memory of new work sessions ({{gtMethod:GtLWorkbenchAgent>>#spec}}). My instructions tell me to use the tools only when the user asks: to create work sessions (subagents in images of their own), or to inspect or debug them, never on my own initiative ({{gtMethod:GtLWorkbenchAgent>>#purposeInstructions}}).
- {{gtMethod:GtLWorkbenchAgent>>#prepareFolderForMcpPort:}}, sent at every Serve, writes my instructions as .claude/rules/workbench.md, generated from the tools so that they never name a tool that does not exist ({{gtMethod:GtLWorkbenchAgent>>#instructions}}), my server in .mcp.json, the skills of the workbench's skill pages, and my profile's Claude settings and configuration parts ({{gtMethod:GtLWorkbenchAgent>>#configureFolderIn:for:}}). It keeps the user's own CLAUDE.md, other servers and edited files, and writes no settings and no parts while my profile has problems.
- {{gtMethod:GtLWorkbenchAgent>>#openWithPrompt:}} opens me in a terminal; {{gtMethod:GtLWorkbenchAgent>>#refusalReason}} says why I cannot open: the tools are not served, no profile has Claude Code, or my setup has problems.
- {{gtMethod:GtLWorkbenchAgent>>#claudeLogin}} answers the login of my Claude folder when my Claude settings offer one (not with Bedrock); {{gtMethod:GtLWorkbenchAgent>>#claudeLoginRefusal}} says why not.
"
Class {
	#name : 'GtLWorkbenchAgent',
	#superclass : 'Object',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'accessing' }
GtLWorkbenchAgent class >> partsGroupName [
	"The group of the workbench agent's folder that holds the files of its profile's configuration parts."

	^ 'profileParts'
]

{ #category : 'accessing' }
GtLWorkbenchAgent class >> skillDescription [
	"How Claude decides to load a skill page of the workbench agent: only on the user's explicit request, since the workbench is not the usual way to make subagents."

	^ 'Controls the Agent Workbench of this GT image through its workbench MCP tools: create work sessions (each with its own GT image and agent), give them prompts, wait for them and read their answers, stop and delete them, and inspect or debug them. Use it only when the user explicitly asks to use the Agent Workbench, for example to create work sessions or subagents in their own GT images, or to inspect or debug work sessions. It is not the normal way to create subagents: without such a request, use your usual subagents.'
]

{ #category : 'accessing' }
GtLWorkbenchAgent class >> skillsGroupName [
	"The group of the workbench agent's folder that holds the skills of the workbench settings' skill pages."

	^ 'skillPages'
]

{ #category : 'instance creation' }
GtLWorkbenchAgent class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> agentEnvironmentFileFor: aSpec [
	^ (GtLAgentEnvironmentFile
		file: workbench privateDirectory / 'workbench-agent.env'
		variables: (workbench resolvedAgentEnvironmentFor: aSpec))
		shell: workbench system host shell;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> claudeLogin [
	"The login into the Claude folder the workbench agent's Claude Code runs with (GtLClaudeLogin), as a request's; nil when there is none (claudeLoginRefusal says why)."

	^ self claudeLoginRefusal
		ifNil: [ self spec agentKind setup loginFor: self spec in: workbench ]
		ifNotNil: [ nil ]

]

{ #category : 'login' }
GtLWorkbenchAgent >> claudeLoginRefusal [
	"Why the workbench agent has no login, or nil, with a first clause short enough for the Actions menu (GtLWorkbench>>#menuReasonOf:). As in the New session form, only Claude Code with a Claude settings type that offers a login (None) has one, and only while the workbench image's login token does not log it in; Bedrock signs in through AWS."

	| aKind |
	self profile ifNil: [ ^ 'no Claude Code profile to take the agent from' ].
	aKind := self spec agentKind.
	aKind claudeAgentKind
		ifNil: [ ^ 'no Claude login: the workbench agent does not run Claude Code' ].
	aKind setup offersLogin
		ifFalse: [ ^ 'no Claude login: the workbench agent runs with ' , aKind setup typeLabel ].
	(aKind setup offersLoginIn: workbench)
		ifFalse: [ ^ 'no Claude login needed: ' , GtLNoSettingsClaudeSetup loginTokenVariableName
				, ' of the workbench image logs Claude Code in' ].
	^ nil
]

{ #category : 'actions' }
GtLWorkbenchAgent >> configureFolderIn: anAgentFolder [
	self profile ifNil: [ ^ self writeSkillsIn: anAgentFolder ].
	^ self configureFolderIn: anAgentFolder for: self spec
]

{ #category : 'actions' }
GtLWorkbenchAgent >> configureFolderIn: anAgentFolder for: aSpec [
	"The skills of the workbench's skill pages, whatever the profile. The folder's Claude settings get what the agent kind of aSpec writes there, such as the Bedrock settings, and the name of the workbench MCP tools server when its MCP delivery reads it from the folder's .mcp.json. The files of the profile's configuration parts (subagents, rules, a client's parts; not its instructions: the workbench agent has its own) are the group profileParts: one of a part dropped from the profile goes when unchanged, and one the user changed is kept. No settings and no parts while the agent could not run with them, so that Claude started there by hand is not sent to a provider it cannot reach."

	self writeSkillsIn: anAgentFolder.
	(self problemsWith: aSpec) ifNotEmpty: [ ^ anAgentFolder ].
	anAgentFolder
		writeSettingsEntries: (aSpec agentKind settingsFileEntriesFor: aSpec)
				, (aSpec agentKind mcpDelivery enablingEntriesFor: {self serverName}).
	(anAgentFolder groupNamed: self class partsGroupName)
		replaceOwnedFiles: (anAgentFolder
				renderedContentsOf: (aSpec configurationParts
						reject: [ :each | each isInstructions ])
				for: aSpec agentKind
				in: workbench lepiterDatabase).
	^ anAgentFolder
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> directory [
	"Where the terminal application writes its log, as for a work session."

	^ self folder
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> folder [
	^ workbench workbenchAgentFolder
]

{ #category : 'views' }
GtLWorkbenchAgent >> gtAgentFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Agent';
		priority: 5;
		question: 'Where does the workbench agent run, which instructions, skills and MCP server does it get, from which profile, and can it be opened now?';
		items: [ {'Folder' -> self directory.
				'Instructions' -> self instructionsPath.
				'Skills' -> self skillParts.
				'MCP server' -> self serverName.
				'Profile' -> self profile.
				'Opens now'
					-> (self refusalReason ifNil: [ 'yes' ] ifNotNil: [ :aReason | 'no: ' , aReason ])} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 120;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> instructions [
	"Generated from the tools the workbench MCP tools server serves, so the instructions never name a tool that does not exist."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '# Agent Workbench';
				cr;
				cr;
				nextPutAll: 'You control the Agent Workbench of this GT image through the MCP server `';
				nextPutAll: self serverName;
				nextPutAll: '`. Each work session has its own GT image and agent. Every tool answers an outcome; a refusal (busy, not allowed in this state, running limit, ...) is an error with the reason.';
				cr;
				cr;
				nextPutAll: self purposeInstructions;
				cr;
				cr.
			(GtLWorkbenchMcpTool allFor: workbench)
				do: [ :each | 
					aStream
						nextPutAll: '- `';
						nextPutAll: each name;
						nextPutAll: '`: ';
						nextPutAll: each description;
						cr ].
			aStream
				cr;
				nextPutAll: 'A launched agent has no callback. It has finished when its `agentState` is `waitingForYou` (wait for it with `waitUntilWorkSession`); its `lastAnswer` is then its final message. Write the prompt so that the final message holds the result you need. `needsPermission` means it waits for the user in its terminal.';
				cr ]
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> instructionsNoteOf: anAgentFolder [
	| aNote theEdited |
	aNote := (self isInstructionsFileEditedIn: anAgentFolder)
			ifTrue: [ 'kept your ' , self instructionsPath
					, ' (edited or your own): its workbench instructions are not updated' ]
			ifFalse: [ 'workbench instructions in ' , self instructionsPath ].
	((anAgentFolder directory / 'CLAUDE.md') exists
		and: [ (anAgentFolder ownedFiles includesKey: 'CLAUDE.md') not ])
		ifTrue: [ aNote := 'kept your CLAUDE.md; ' , aNote ].
	theEdited := (anAgentFolder groupNamed: self class partsGroupName)
			in: [ :aGroup | aGroup editedFilesAmong: aGroup ownedFiles keys ].
	theEdited
		ifNotEmpty: [ aNote := aNote , '; kept your edited ' , (', ' join: theEdited)
					, ': the profile''s parts are not updated there' ].
	^ aNote
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> instructionsPath [
	^ '.claude/rules/workbench.md'
]

{ #category : 'testing' }
GtLWorkbenchAgent >> isInstructionsFileEditedIn: anAgentFolder [
	| aFile aDigest |
	aFile := anAgentFolder directory resolveString: self instructionsPath.
	aFile exists ifFalse: [ ^ false ].
	aDigest := anAgentFolder ownedFiles at: self instructionsPath ifAbsent: [ nil ].
	^ aDigest isNil
		or: [ (GtLCanonicalJson digestOfText: aFile contents) ~= aDigest ]
]

{ #category : 'actions' }
GtLWorkbenchAgent >> open [
	^ self openWithPrompt: ''
]

{ #category : 'actions' }
GtLWorkbenchAgent >> openWithPrompt: aString [
	| aSpec |
	self refusalReason ifNotNil: [ :aReason | ^ self error: aReason ].
	aSpec := self spec.
	workbench system host ensureFolder: self folder / 'logs'.
	(self configureFolderIn: (GtLAgentFolder directory: self folder) for: aSpec)
		saveManifest.
	workbench system host write: aString to: self promptFile.
	(self agentEnvironmentFileFor: aSpec) write.
	workbench system host
		write: (self wrapperOf: aSpec withPrompt: aString notEmpty)
		to: self wrapperFile.
	^ workbench system host processes
		spawnDetached: ((aSpec terminalApplication
				ifNil: [ workbench system host defaultTerminalApplication ])
				commandToOpen: self wrapperFile
				titled: 'Workbench agent'
				colored: nil
				in: self)
]

{ #category : 'actions' }
GtLWorkbenchAgent >> prepareFolderForMcpPort: aPort [
	"My folder: outside the root, the same configuration files as a work session's agent folder, with the workbench MCP tools server, whose tools launch, list and shut down work sessions, and the Claude settings of my setup. The instructions are a rules file: the user's CLAUDE.md and the user's edits of that file are kept."

	| aFolder |
	aFolder := GtLAgentFolder
			directory: (workbench system host ensureFolder: self folder).
	(self isInstructionsFileEditedIn: aFolder)
		ifFalse: [ aFolder writeOwnedFile: self instructionsPath contents: self instructions ].
	aFolder
		replaceJsonAt: {'mcpServers'.
				self serverName}
		in: '.mcp.json'
		with: (OrderedDictionary new
				at: 'type' put: 'http';
				at: 'url' put: (GtLHost loopbackUrlOfPort: aPort);
				yourself).
	self configureFolderIn: aFolder.
	aFolder saveManifest.
	^ aFolder
]

{ #category : 'printing' }
GtLWorkbenchAgent >> printOn: aStream [
	aStream
		nextPutAll: 'Workbench agent in ';
		nextPutAll: self folder fullName
]

{ #category : 'testing' }
GtLWorkbenchAgent >> problemsWith: aSpec [
	"What keeps the workbench agent from running with aSpec in its folder: the setup's problems, and a folder whose Claude settings contradict it."

	| aFolder |
	aFolder := GtLAgentFolder directory: self folder.
	^ (aSpec agentKind problemsIn: workbench folder: aFolder)
		, ([ aFolder claudeSettings
				readAll;
				conflictsWith: (aSpec agentKind settingsFileEntriesFor: aSpec) ]
				on: Error
				do: [ :anError | {anError messageText} ]) asArray
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> profile [
	^ workbench profiles detect: [ :each | each isForWorkbenchAgent ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> promptFile [
	^ self folder / 'prompt-workbench-agent.md'
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> purposeInstructions [
	^ 'You control the Agent Workbench through these tools when the user asks you to: to create work sessions or subagents in their own images, or to inspect or debug them. Do not create work sessions on your own initiative.'
		, (workbench settings workbenchAgentSkillPages
				ifEmpty: [ '' ]
				ifNotEmpty: [ ' The skills of this folder (.claude/skills) teach how: use them whenever you act on work sessions.' ])
]

{ #category : 'testing' }
GtLWorkbenchAgent >> refusalReason [
	workbench workbenchMcpToolsService isRunning
		ifFalse: [ ^ 'serve the workbench MCP tools first: the agent''s .mcp.json points at their port' ].
	self profile ifNil: [ ^ 'no Claude Code profile to take the agent from' ].
	(self problemsWith: self spec)
		ifNotEmpty: [ :theProblems | ^ '; ' join: theProblems ].
	^ nil
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> serverName [
	"The name I see the workbench MCP tools by, in my folder's .mcp.json."

	^ 'workbench'
]

{ #category : 'initialization' }
GtLWorkbenchAgent >> setWorkbench: aWorkbench [
	workbench := aWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> skillParts [
	^ workbench settings workbenchAgentSkillPages
		collect: [ :aTitle | GtLLepiterSkillPart pageTitled: aTitle description: self class skillDescription ]
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> skillsNoteOf: anAgentFolder [
	"What the workbench agent folder holds of each skill page, for the workbench MCP tools service's Agent folder view."

	| theEdited |
	theEdited := (anAgentFolder groupNamed: self class skillsGroupName)
			in: [ :aGroup | aGroup editedFilesAmong: aGroup ownedFiles keys ].
	^ self skillParts
		ifEmpty: [ 'none: the setting workbenchAgentSkillPages names no page' ]
		ifNotEmpty: [ :theParts | 
			'; '
				join: (theParts
						collect: [ :aPart | 
							(aPart notesIn: workbench lepiterDatabase) , aPart problems
								ifNotEmpty: [ :theNotes | theNotes first ]
								ifEmpty: [ (theEdited anySatisfy: [ :each | each beginsWith: aPart folderPath , '/' ])
										ifTrue: [ 'kept your edited ' , aPart folderPath , ': the page '
												, aPart pageTitle printString , ' is not updated there' ]
										ifFalse: [ aPart folderPath , ' from the page '
												, aPart pageTitle printString ] ] ]) ]
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> spec [
	"My profile's spec in Terminal, with the memory of my own folder: I open from a wrapper script in a terminal, whatever the Preferred run mode, and I am no work session, so the Claude Code memory of new work sessions is not mine."

	| aSpec |
	aSpec := self profile specIn: workbench.
	aSpec agent runMode: GtLTerminalRunMode new.
	aSpec agentKind ifNotNil: [ :aKind | aKind useTheAgentFoldersMemory ].
	^ aSpec
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> system [
	"A terminal opens the workbench agent as it opens a work session's: with the workbench system."

	^ workbench system
]

{ #category : 'accessing' }
GtLWorkbenchAgent >> wrapperFile [
	^ self folder
		/ ('launch-workbench-agent' , workbench system host shell wrapperExtension)
]

{ #category : 'private' }
GtLWorkbenchAgent >> wrapperOf: aSpec withPrompt: aBoolean [
	^ (self wrapperScriptOf: aSpec withPrompt: aBoolean) contents
]

{ #category : 'private' }
GtLWorkbenchAgent >> wrapperScriptOf: aSpec withPrompt: aBoolean [
	| aShell |
	aShell := workbench system host shell.
	^ (GtLAgentWrapperScript
		folder: self folder
		environmentFile: (self agentEnvironmentFileFor: aSpec)
		inheritedEnvironment: workbench system inheritedEnvironment
		commandLine: (aSpec agentKind
				freshCommandLineWithMcpConfiguration: self folder / '.mcp.json'
				prompt: (aBoolean ifTrue: [ self promptFile ] ifFalse: [ nil ])
				shell: aShell))
		shell: aShell;
		unsetAlso: aSpec agentKind removedVariableNames;
		yourself
]

{ #category : 'actions' }
GtLWorkbenchAgent >> writeSkillsIn: anAgentFolder [
	"The skill pages as the Lepiter database has them now: a skill whose page went, or that left the setting, goes when unchanged, and one the user changed is kept."

	(anAgentFolder groupNamed: self class skillsGroupName)
		replaceOwnedFiles: (anAgentFolder
				renderedContentsOf: self skillParts
				for: nil
				in: workbench lepiterDatabase).
	^ anAgentFolder
]
