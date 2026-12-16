"
I am the manager's own agent, on the manager agent folder, whose .mcp.json points at the port of the manager tools. I take the agent kind, environment and terminal of the first profile of my workbench that is for the manager agent (isForManagerAgent: its launch mode starts the agent from a wrapper script and its agent kind can run the manager agent), and my wrapper is a GtLAgentWrapperScript, as a work session's agent has, that execs the agent kind's command line. I prepare my folder for the port of the manager tools (prepareFolderForMcpPort:): my instructions, generated from those tools, as a rules file, the manager's server (serverName) in its .mcp.json, and the skills, settings and configuration parts of configureFolderIn:for:. The folder keeps no conversation state of mine.
"
Class {
	#name : 'GtLManagerAgent',
	#superclass : 'Object',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
}

{ #category : 'accessing' }
GtLManagerAgent class >> partsGroupName [
	"The group of the manager agent's folder that holds the files of its profile's configuration parts."

	^ 'profileParts'
]

{ #category : 'accessing' }
GtLManagerAgent class >> skillDescription [
	"How Claude decides to load a skill page of the manager agent: only on the user's explicit request, since the workbench is not the usual way to make sub-agents."

	^ 'Controls the Agent Workbench of this GT image through its workbench MCP tools: create work sessions (each with its own GT image and agent), give them prompts, wait for them and read their answers, stop and delete them, and inspect or debug them. Use it only when the user explicitly asks to use the Agent Workbench, for example to create work sessions or sub-agents in their own GT images, or to inspect or debug work sessions. It is not the normal way to create sub-agents: without such a request, use your usual sub-agents.'
]

{ #category : 'accessing' }
GtLManagerAgent class >> skillsGroupName [
	"The group of the manager agent's folder that holds the skills of the workbench settings' skill pages."

	^ 'skillPages'
]

{ #category : 'instance creation' }
GtLManagerAgent class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'accessing' }
GtLManagerAgent >> agentEnvironmentFileFor: aSpec [
	^ (GtLAgentEnvironmentFile
		file: workbench privateDirectory / 'manager-agent.env'
		variables: (workbench resolvedAgentEnvironmentFor: aSpec))
		shell: workbench environment platform shell;
		yourself
]

{ #category : 'accessing' }
GtLManagerAgent >> claudeLogin [
	"The login into the Claude folder the manager agent's Claude Code runs with (GtLClaudeLogin), as a request's; nil when there is none (claudeLoginRefusal says why)."

	^ self claudeLoginRefusal
		ifNil: [ self spec agentKind setup loginFor: self spec in: workbench ]
		ifNotNil: [ nil ]

]

{ #category : 'login' }
GtLManagerAgent >> claudeLoginRefusal [
	"Why the manager agent has no login, or nil, with a first clause short enough for the Actions menu (GtLWorkbench>>#menuReasonOf:). As in the New session form, only Claude Code with a Claude settings type that offers a login (None) has one; Bedrock signs in through AWS."

	| aKind |
	self profile
		ifNil: [ ^ 'no Claude-in-Terminal profile to take the agent from' ].
	aKind := self spec agentKind.
	aKind claudeAgentKind
		ifNil: [ ^ 'no Claude login: the manager agent does not run Claude Code' ].
	aKind setup offersLogin
		ifFalse: [ ^ 'no Claude login: the manager agent runs with ' , aKind setup typeLabel ].
	^ nil
]

{ #category : 'actions' }
GtLManagerAgent >> configureFolderIn: anAgentFolder [
	self profile ifNil: [ ^ self writeSkillsIn: anAgentFolder ].
	^ self configureFolderIn: anAgentFolder for: self spec
]

{ #category : 'actions' }
GtLManagerAgent >> configureFolderIn: anAgentFolder for: aSpec [
	"The skills of the workbench's skill pages, whatever the profile. The folder's Claude settings get what the agent kind of aSpec writes there, such as the Bedrock settings, and the name of the manager's server when its MCP delivery reads it from the folder's .mcp.json. The files of the profile's configuration parts (sub-agents, rules, a client's parts; not its instructions: the manager agent has its own) are the group profileParts: one of a part dropped from the profile goes when unchanged, and one the user changed is kept. No settings and no parts while the agent could not run with them, so that Claude started there by hand is not sent to a provider it cannot reach."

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
GtLManagerAgent >> directory [
	"Where the terminal application writes its log, as for a work session."

	^ self folder
]

{ #category : 'accessing' }
GtLManagerAgent >> environment [
	"A terminal opens the manager's agent as it opens a work session's: in the workbench's environment."

	^ workbench environment
]

{ #category : 'accessing' }
GtLManagerAgent >> folder [
	^ workbench managerAgentFolder
]

{ #category : 'accessing' }
GtLManagerAgent >> instructions [
	"Generated from the tools the manager's MCP server serves, so the instructions never name a tool that does not exist."

	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '# Agent Workbench manager';
				cr;
				cr;
				nextPutAll: 'You control the Agent Workbench of this GT image through the MCP server `';
				nextPutAll: self serverName;
				nextPutAll: '`. Each work session has its own GT image and agent. Every tool answers an outcome; a refusal (busy, not allowed in this state, capacity, ...) is an error with the reason.';
				cr;
				cr;
				nextPutAll: self purposeInstructions;
				cr;
				cr.
			(GtLWorkbenchTool allFor: workbench)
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
GtLManagerAgent >> instructionsNoteOf: anAgentFolder [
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
GtLManagerAgent >> instructionsPath [
	^ '.claude/rules/workbench.md'
]

{ #category : 'testing' }
GtLManagerAgent >> isInstructionsFileEditedIn: anAgentFolder [
	| aFile aDigest |
	aFile := anAgentFolder directory resolveString: self instructionsPath.
	aFile exists ifFalse: [ ^ false ].
	aDigest := anAgentFolder ownedFiles at: self instructionsPath ifAbsent: [ nil ].
	^ aDigest isNil or: [ (GtLAtomicFile digestOf: aFile contents) ~= aDigest ]
]

{ #category : 'actions' }
GtLManagerAgent >> open [
	^ self openWithPrompt: ''
]

{ #category : 'actions' }
GtLManagerAgent >> openWithPrompt: aString [
	| aSpec |
	self refusalReason ifNotNil: [ :aReason | ^ self error: aReason ].
	aSpec := self spec.
	(self folder / 'logs') ensureCreateDirectory.
	(self configureFolderIn: (GtLAgentFolder directory: self folder) for: aSpec)
		saveManifest.
	(GtLAtomicFile on: self promptFile) write: aString.
	(self agentEnvironmentFileFor: aSpec) write.
	(GtLAtomicFile on: self wrapperFile)
		write: (self wrapperOf: aSpec withPrompt: aString notEmpty).
	^ workbench environment processRunner
		spawnDetached: ((aSpec terminalApplication
				ifNil: [ workbench environment platform defaultTerminalApplication ])
				commandToOpen: self wrapperFile
				titled: 'Workbench manager'
				colored: nil
				in: self)
]

{ #category : 'actions' }
GtLManagerAgent >> prepareFolderForMcpPort: aPort [
	"My folder: outside the root, the same configuration files as a work session's agent folder, with the manager's MCP server whose tools launch, list and shut down work sessions, and the Claude settings of my setup. The instructions are a rules file: the user's CLAUDE.md and the user's edits of that file are kept."

	| aFolder |
	aFolder := GtLAgentFolder directory: self folder ensureCreateDirectory.
	(self isInstructionsFileEditedIn: aFolder)
		ifFalse: [ aFolder writeOwnedFile: self instructionsPath contents: self instructions ].
	aFolder
		replaceJsonAt: {'mcpServers'.
				self serverName}
		in: '.mcp.json'
		with: (OrderedDictionary new
				at: 'type' put: 'http';
				at: 'url' put: 'http://localhost:' , aPort printString , '/';
				yourself).
	self configureFolderIn: aFolder.
	aFolder saveManifest.
	^ aFolder
]

{ #category : 'printing' }
GtLManagerAgent >> printOn: aStream [
	aStream
		nextPutAll: 'Manager agent in ';
		nextPutAll: self folder fullName
]

{ #category : 'testing' }
GtLManagerAgent >> problemsWith: aSpec [
	"What keeps the manager agent from running with aSpec in its folder: the setup's problems, and a folder whose Claude settings contradict it."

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
GtLManagerAgent >> profile [
	^ workbench profiles detect: [ :each | each isForManagerAgent ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLManagerAgent >> promptFile [
	^ self folder / 'prompt-manager.md'
]

{ #category : 'accessing' }
GtLManagerAgent >> purposeInstructions [
	^ 'You control the Agent Workbench through these tools when the user asks you to: to create work sessions or sub-agents in their own images, or to inspect or debug them. Do not create work sessions on your own initiative.'
		, (workbench settings managerAgentSkillPages
				ifEmpty: [ '' ]
				ifNotEmpty: [ ' The skills of this folder (.claude/skills) teach how: use them whenever you act on work sessions.' ])
]

{ #category : 'testing' }
GtLManagerAgent >> refusalReason [
	workbench managerService isRunning
		ifFalse: [ ^ 'serve the manager tools first: the agent''s .mcp.json points at their port' ].
	self profile
		ifNil: [ ^ 'no Claude-in-Terminal profile to take the agent from' ].
	(self problemsWith: self spec)
		ifNotEmpty: [ :theProblems | ^ '; ' join: theProblems ].
	^ nil
]

{ #category : 'accessing' }
GtLManagerAgent >> serverName [
	"The name I see the manager tools by, in my folder's .mcp.json."

	^ 'workbench'
]

{ #category : 'initialization' }
GtLManagerAgent >> setWorkbench: aWorkbench [
	workbench := aWorkbench
]

{ #category : 'accessing' }
GtLManagerAgent >> skillParts [
	^ workbench settings managerAgentSkillPages
		collect: [ :aTitle | GtLLepiterSkillPart pageTitled: aTitle description: self class skillDescription ]
]

{ #category : 'accessing' }
GtLManagerAgent >> skillsNoteOf: anAgentFolder [
	"What the manager agent folder holds of each skill page, for the manager service's Agent folder view."

	| theEdited |
	theEdited := (anAgentFolder groupNamed: self class skillsGroupName)
			in: [ :aGroup | aGroup editedFilesAmong: aGroup ownedFiles keys ].
	^ self skillParts
		ifEmpty: [ 'none: the setting managerAgentSkillPages names no page' ]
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
GtLManagerAgent >> spec [
	^ self profile specIn: workbench
]

{ #category : 'accessing' }
GtLManagerAgent >> wrapperFile [
	^ self folder
		/ ('launch-manager' , workbench environment platform shell wrapperExtension)
]

{ #category : 'private' }
GtLManagerAgent >> wrapperOf: aSpec withPrompt: aBoolean [
	^ (self wrapperScriptOf: aSpec withPrompt: aBoolean) contents
]

{ #category : 'private' }
GtLManagerAgent >> wrapperScriptOf: aSpec withPrompt: aBoolean [
	| aShell |
	aShell := workbench environment platform shell.
	^ (GtLAgentWrapperScript
		folder: self folder
		environmentFile: (self agentEnvironmentFileFor: aSpec)
		inheritedEnvironment: workbench environment inheritedEnvironment
		commandLine: (aSpec agentKind
				freshCommandLineWithMcpConfiguration: self folder / '.mcp.json'
				prompt: (aBoolean ifTrue: [ self promptFile ] ifFalse: [ nil ])
				shell: aShell))
		shell: aShell;
		unsetAlso: aSpec agentKind removedVariableNames;
		yourself
]

{ #category : 'actions' }
GtLManagerAgent >> writeSkillsIn: anAgentFolder [
	"The skill pages as the Lepiter database has them now: a skill whose page went, or that left the setting, goes when unchanged, and one the user changed is kept."

	(anAgentFolder groupNamed: self class skillsGroupName)
		replaceOwnedFiles: (anAgentFolder
				renderedContentsOf: self skillParts
				for: nil
				in: workbench lepiterDatabase).
	^ anAgentFolder
]
