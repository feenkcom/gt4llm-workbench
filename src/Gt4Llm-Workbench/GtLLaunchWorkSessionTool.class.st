"
I am the launchWorkSession tool: I create a work session from a profile and a first prompt, and answer its summary at once.

The profile is the one named by profileName, else the quick-start profile ({{gtMethod:GtLWorkbench>>#quickStartProfile}}). The other arguments change what the profile filled in the request ({{gtClass:GtLWorkSessionRequest}}), each through the edit the New session form makes ({{gtMethod:GtLLaunchWorkSessionTool>>#settingsEdits}}); agent and runMode come first, so that the other edits apply to the agent the session gets. An argument the request cannot take is an error that names it, and nothing is created.

The create runs in the background. I wait only until it has named the work session (at most the probe timeout), so that my answer has the workSessionId to wait on with waitUntilWorkSession; a refused create is an error with the reason, never the summary of a work session that does not exist.
"
Class {
	#name : 'GtLLaunchWorkSessionTool',
	#superclass : 'GtLWorkbenchMcpTool',
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'private' }
GtLLaunchWorkSessionTool >> agentChoices [
	"The agent argument's values, and the agent kind choice each one is (GtLWorkSessionRequest>>#useAgentKindChoice:): every agent kind the tools offer (GtLAgentKind class>>#isOfferedByTheTools), by name."

	^ (((GtLAgentKind allSubclasses select: [ :each | each isOfferedByTheTools ])
		asSortedCollection: [ :a :b | a toolName <= b toolName ])
		collect: [ :each | each toolName -> each new formChoice ]) asOrderedDictionary
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> agentDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Agent';
		accessor: #agent;
		comment: 'claude (Claude Code) or codex (Codex), instead of the profile''s agent, as listProfiles and listWorkSessions name them; the run mode, title, prompt, image, instructions, MCP servers and agent folder choice stay, the agent''s own settings are its defaults. For a profile without an agent, the agent runs in the Preferred run mode when it can run there, else in the first run mode it can run in (listProfiles launchRunMode), unless runMode says otherwise. Not with noAgent.';
		propertyAt: 'enum' put: self agentChoices keys asArray;
		yourself
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> applyEditsFrom: theArguments to: aRequest [
	"The problem of the first launch argument the request cannot take, or nil: an edit that signals, or one the request refuses (lastRefusal)."

	(self conflictIn: theArguments) ifNotNil: [ :aProblem | ^ aProblem ].
	self settingsEdits
		keysAndValuesDo: [ :aKey :anEdit | 
			(theArguments at: aKey ifAbsent: [ nil ])
				ifNotNil: [ :aValue | 
					([ anEdit value: aRequest value: aValue.
					aRequest lastRefusal ifNotNil: [ :aRefusal | aRefusal text ] ]
						on: Error
						do: [ :anError | anError messageText ifNil: [ anError class name ] ])
						ifNotNil: [ :aReason | 
							^ GtLWorkbenchMcpToolProblem new
								errorMessage: 'launch argument ' , aKey , ' ' , aValue printString , ': ' , aReason;
								yourself ] ] ].
	^ nil
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> conflictIn: theArguments [
	"Arguments that ask for two things are refused before anything is created: noAgent true with an agent or a run mode (noAgent starts only the image), releaseTag with existingInstallation (each names the image), and two of existingAgentFolder, sharedAgentFolder and newAgentFolder true (each names the agent folder)."

	| theGiven theFolders |
	theGiven := [ :theKeys | theKeys select: [ :each | (theArguments at: each ifAbsent: [ nil ]) notNil ] ].
	(theArguments at: 'noAgent' ifAbsent: [ nil ]) = true
		ifTrue: [ (theGiven value: #('agent' 'runMode'))
				ifNotEmpty: [ :theKeys | 
					^ GtLWorkbenchMcpToolProblem new
						errorMessage: 'launch arguments noAgent and ' , (' and ' join: theKeys)
								, ' exclude each other: noAgent true starts only the image';
						yourself ] ].
	(theGiven value: #('releaseTag' 'existingInstallation')) size = 2
		ifTrue: [ ^ GtLWorkbenchMcpToolProblem new
				errorMessage: 'launch arguments releaseTag and existingInstallation exclude each other: each names the image the work session runs';
				yourself ].
	theFolders := (theGiven value: #('existingAgentFolder' 'sharedAgentFolder'))
			, ((theArguments at: 'newAgentFolder' ifAbsent: [ nil ]) = true
					ifTrue: [ #('newAgentFolder') ]
					ifFalse: [ #() ]).
	theFolders size >= 2
		ifTrue: [ ^ GtLWorkbenchMcpToolProblem new
				errorMessage: 'launch arguments ' , (' and ' join: theFolders)
						, ' exclude each other: each names the agent folder';
				yourself ].
	^ nil
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> continueConversationDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Continue conversation';
		accessor: #continueConversation;
		comment: 'The id of a conversation the agent keeps (for Claude Code, a transcript of the Claude folder the session runs with, the claudeFolder listProfiles names: the folder stored in the profile template''s setup, else the profile''s CLAUDE_CONFIG_DIR, else the workbench setting claudeFolder, else ~/.claude of the agent''s HOME; no other folder is searched; for Codex, a session of its Codex home), such as one whose work session and folders were deleted: the new work session continues it instead of starting a new one.'
]

{ #category : 'accessing' }
GtLLaunchWorkSessionTool >> description [
	^ 'Starts a new work session (its own GT image and agent) with the profile named by profileName (listProfiles names them; by default the quick-start profile) and the prompt as the agent''s first message. folderName names the session folder (by default session-<yyyymmdd>-<hhmm>-<4 base-36 characters>). title is the title of the work session, kept over the agent''s own (by default the agent''s title, else the first line of the prompt; with noAgent, the folder name). Optional changes to the settings the profile fills: agent (claude for Claude Code, codex for Codex) and runMode (terminal or acp; by default the workbench''s Preferred run mode when the agent can run in it, else the first run mode the agent can run in, listProfiles launchRunMode), applied first; setup (Smalltalk source run in the agent image once it is ready; its answer replaces {setup} in the prompt, or is appended), window (gtWindow, windowLater: a GT VM that opens a window later, or headless), releaseTag, existingInstallation, existingAgentFolder (an existing folder, by its absolute path), sharedAgentFolder (a shared agent folder <root>/agents-shared/<name>, made at the first start) or newAgentFolder (true: a new folder of its own); without them, the folder the workbench setting Default shared agent folder names when its folder configuration, with all the other arguments applied, fits the launch, else a new folder of its own (the answer''s notes say why), noAgent, memory (where the agent keeps its memory instead of the workbench setting Claude Code memory of new work sessions: for Claude Code agentFolder, off, the name of a memory folder under the root or an absolute path; for Codex, which keeps memories per Codex home, codexHome, on or off), instructions (the agent''s instructions file: CLAUDE.md for Claude Code, AGENTS.md for Codex), mcpPort, continueConversation (the id of a conversation the agent keeps, such as one whose folder is gone: Claude Code''s is looked up only in the Claude folder the new work session runs with, the claudeFolder of its profile in listProfiles, and copied into the new agent folder; Codex resumes its own from its Codex home there; the agent continues it with the prompt). The Claude folder is the profile''s: choose the profile whose claudeFolder has the conversation. An agent through ACP without a window cannot show its permission prompts and questions: they wait until a person answers them in the workbench (Answer the agent) or opens a GT window, so an unattended worker needs a profile whose agent never asks. Starts a due look-up of the latest GT release without waiting for it: the session takes the tag known now. Answers its summary at once, with the notes of the launch (why the Default shared agent folder was not taken, a Claude folder not logged in or not through its first-run onboarding, ...); the session goes on in the background. A refused launch (running limit, ports, a problem of the settings) is an error with the reason. Then wait with waitUntilWorkSession agentState waitingForYou and read lastAnswer; ask the new agent in the prompt to end with the result you need.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> existingAgentFolderDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Existing agent folder';
		accessor: #existingAgentFolder;
		comment: 'The absolute path of an existing folder to run the agent in, instead of a new folder of its own, kept as its real path with every link resolved; other work sessions may run theirs there too (listWorkSessions agentFolder names their folders). The folder holds one configuration: a work session whose agent, sign-in type, MCP delivery into the folder or configuration parts differ from those of the work session that configured it first is refused, while the model, effort, permission mode, memory and run mode may differ. Its configuration is written at the first start and again by Refresh configuration. Not with sharedAgentFolder or newAgentFolder.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> existingInstallationDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Existing installation';
		accessor: #existingInstallation;
		comment: 'Use the GT installation in this folder in place (it is never deleted); not together with releaseTag.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> folderNameDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Folder name';
		accessor: #folderName;
		comment: 'The name of the session folder and of its new agent folder (lower-case letters a-z, digits and -, at most 64 characters, not an existing folder); by default session-<yyyymmdd>-<hhmm>-<4 base-36 characters>.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> instructionsDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Instructions';
		accessor: #instructions;
		comment: 'The instructions file of a new agent folder (CLAUDE.md for Claude Code, AGENTS.md for Codex), as text instead of the profile''s instructions page.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> mcpPortDescription [
	<magritteDescription>
	^ MANumberDescription new
		label: 'MCP port';
		accessor: #mcpPort;
		comment: 'The port of the image''s MCP server; by default a free port of the workbench''s MCP range (the setting mcpPortRange).'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> memoryDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Memory';
		accessor: #memory;
		comment: 'Where the agent keeps its memory, instead of the workbench setting Claude Code memory of new work sessions (by default Claude''s default). Claude Code: agentFolder (Claude''s default: the memory of the agent folder''s project in the Claude folder, shared by the work sessions started in that folder or git repository), off, the name of a memory folder (<root>/memories/<name>, made at the first launch; every work session that names it shares it) or an absolute path. Codex keeps memories per Codex home: codexHome (the home''s own setting, the default), on or off. No workbench tool changes it later: when a start through ACP refuses it, sendPrompt with runMode terminal runs the agent in a Terminal, or deleteWorkSession and launchWorkSession choose another memory. Not with noAgent.'
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> missingPromptIn: theArguments [
	"A launch of an agent needs its first message; only noAgent true starts without one."

	(theArguments at: 'noAgent' ifAbsent: [ nil ]) = true ifTrue: [ ^ nil ].
	^ ((theArguments at: 'prompt' ifAbsent: [ nil ]) ifNil: [ '' ]) isEmpty
		ifTrue: [ GtLWorkbenchMcpToolProblem new
				errorMessage: 'launch argument prompt is missing: it is the first message of the agent; only noAgent true starts without one';
				yourself ]
		ifFalse: [ nil ]
]

{ #category : 'accessing' }
GtLLaunchWorkSessionTool >> name [
	^ 'launchWorkSession'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> newAgentFolderDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'New agent folder';
		accessor: #newAgentFolder;
		comment: 'true: the agent runs in a new folder of its own, <root>/agents/<folder name>, also when the workbench setting Default shared agent folder names a folder. Without it, a launch takes that folder when its configuration fits and a new folder of its own otherwise. Not with existingAgentFolder or sharedAgentFolder.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> noAgentDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'No agent';
		accessor: #noAgent;
		comment: 'true: only the image (a worker), no agent.'
]

{ #category : 'executing' }
GtLLaunchWorkSessionTool >> privatePerformToolCall: aToolCall inContext: anExecutionContext [
	"The first prompt is not persisted as the title: it would win over the agent's rename. A due look-up of the latest GT release starts without waiting: this launch takes the tag known now. A refused create is an error with its reason, never the summary of a work session that does not exist. A launch argument the request cannot take is an error that names the argument, before anything is created. The Default shared agent folder is fitted once more with all the arguments applied. The summary carries the notes of the request (GtLWorkSessionRequest>>#notes), such as why the Default shared agent folder was not taken."

	| theArguments aProfile aRequest theNotes anOutcome |
	theArguments := aToolCall arguments.
	aProfile := self
			profileFrom: theArguments
			ifNone: [ :aName | ^ GtLWorkbenchMcpUnknownProfile profileName: aName ].
	(self missingPromptIn: theArguments) ifNotNil: [ :aProblem | ^ aProblem ].
	self workbench refreshLatestGtRelease.
	aRequest := self requestFrom: theArguments profile: aProfile.
	(self applyEditsFrom: theArguments to: aRequest)
		ifNotNil: [ :aProblem | ^ aProblem ].
	aRequest fitTheDefaultAgentFolder.
	theNotes := aRequest notes.
	anOutcome := self
			outcomeOf: (self untilNamed: (self workbench create: aRequest)).
	((anOutcome isKindOf: GtLWorkSessionSummary) and: [ theNotes notEmpty ])
		ifTrue: [ anOutcome notes: theNotes ].
	^ anOutcome
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> profileFrom: theArguments ifNone: aBlock [
	^ (theArguments at: 'profileName' ifAbsent: [ nil ])
		ifNil: [ self workbench quickStartProfile ]
		ifNotNil: [ :aName | 
			self workbench profiles
				detect: [ :each | each name = aName ]
				ifNone: [ aBlock value: aName ] ]
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> profileNameDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Profile name';
		accessor: #profileName;
		comment: 'The name of a workbench profile, as listProfiles names them; by default the quick-start profile (isQuickStart in listProfiles).'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> promptDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Prompt';
		accessor: #prompt;
		comment: 'The first message of the new agent; required, except with noAgent true, which does not use it.'
]

{ #category : 'executing' }
GtLLaunchWorkSessionTool >> promptTemplateFor: aPrompt [
	^ (aPrompt includesSubstring: '{setup}')
		ifTrue: [ aPrompt ]
		ifFalse: [ '{prompt}' , String cr , String cr , '{setup}' ]
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> releaseTagDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Release tag';
		accessor: #releaseTag;
		comment: 'The GT release the image downloads: a tag such as v1.2.0 (not older than '
				, GtLReleaseImageSource oldestSupportedTag
				, ', the oldest supported release), latest (the latest release on GitHub; while it is not known, the workbench image''s own) or workbenchImage (the release the workbench image runs). By default the profile''s, which for the built-in profiles is the workbench setting GT release of new agent images; listProfiles says which tag each profile takes now. Not together with existingInstallation.'
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> requestFrom: theArguments profile: aProfile [
	^ (GtLWorkSessionRequest workbench: self workbench profile: aProfile)
		prompt: (theArguments at: 'prompt' ifAbsent: [ '' ]);
		title: (theArguments at: 'title' ifAbsent: [ nil ]);
		folderName: (theArguments at: 'folderName' ifAbsent: [ nil ]);
		yourself
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> runModeChoices [
	"The runMode argument's values, and the run mode choice each one is (GtLWorkSessionRequest>>#useRunModeChoice:)."

	^ GtLAgentRunMode toolChoices
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> runModeDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Run mode';
		accessor: #runMode;
		comment: 'terminal (the agent''s command line in a terminal window) or acp (inside the agent image, in its ACP tab), instead of the default: the workbench setting Preferred run mode when the agent can run in it, else the first run mode it can run in (listProfiles launchRunMode); applied after agent. The work session keeps it until a start in another run mode (sendPrompt runMode). A run mode the agent cannot run in is refused with the reason. Not with noAgent.';
		propertyAt: 'enum' put: self runModeChoices keys asArray;
		yourself
]

{ #category : 'executing' }
GtLLaunchWorkSessionTool >> settingsEdits [
	"The launch arguments that change the settings the profile filled, each through the request's intention-revealing edit, as the New session form does. The agent and the run mode come first, so that the other edits apply to the agent the session gets."

	^ OrderedDictionary new
		at: 'agent'
			put: [ :aRequest :aName | self useAgentNamed: aName in: aRequest ];
		at: 'runMode'
			put: [ :aRequest :aName | self useRunModeNamed: aName in: aRequest ];
		at: 'setup'
			put: [ :aRequest :aSource | 
				aRequest
					runSetupSource: aSource
					thenPrompt: (self promptTemplateFor: aRequest prompt) ];
		at: 'window' put: [ :aRequest :aKey | aRequest useWindowChoice: aKey ];
		at: 'releaseTag' put: [ :aRequest :aTag | aRequest useReleaseImage: aTag ];
		at: 'existingInstallation'
			put: [ :aRequest :aPath | aRequest useExistingInstallation: aPath ];
		at: 'existingAgentFolder'
			put: [ :aRequest :aPath | aRequest useExistingAgentFolder: aPath ];
		at: 'sharedAgentFolder'
			put: [ :aRequest :aName | aRequest useSharedAgentFolder: aName ];
		at: 'newAgentFolder'
			put: [ :aRequest :aBoolean | aBoolean = true ifTrue: [ aRequest useNewAgentFolder ] ];
		at: 'noAgent'
			put: [ :aRequest :aBoolean | aBoolean = true ifTrue: [ aRequest useNoAgent ] ];
		at: 'memory' put: [ :aRequest :aString | aRequest useMemory: aString ];
		at: 'instructions'
			put: [ :aRequest :aString | aRequest useInstructionsText: aString ];
		at: 'mcpPort'
			put: [ :aRequest :aNumber | aRequest port: aNumber asNumber asInteger forService: 'mcp' ];
		at: 'continueConversation'
			put: [ :aRequest :anId | aRequest continueConversationWithId: anId ];
		yourself
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> setupDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Setup';
		accessor: #setup;
		comment: 'Smalltalk source evaluated in the agent image when it is ready, before the agent starts; its string answer replaces {setup} in the prompt (or is appended to it).'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> sharedAgentFolderDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Shared agent folder';
		accessor: #sharedAgentFolder;
		comment: 'The name of a shared agent folder, <root>/agents-shared/<name> (lower-case letters a-z, digits and -; an empty name is default), made at the first start that uses it: the agent runs there instead of in a new folder of its own or the folder of the workbench setting Default shared agent folder. Work sessions on one folder share what Claude Code keeps per folder (its default memory, the project of its transcripts, the approvals, a CLAUDE.md kept by hand), each with its own image and MCP servers. The folder holds one configuration, as with existingAgentFolder; no Delete deletes a shared folder. Not with existingAgentFolder or newAgentFolder.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> titleDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Title';
		accessor: #title;
		comment: 'The title of the work session, kept over the agent''s own; by default the agent''s title, else the first line of the prompt.'
]

{ #category : 'running' }
GtLLaunchWorkSessionTool >> untilNamed: anOperation [
	"The create runs in the background and names the work session in its first steps; the workbench image needs that id to wait on, list or shut down what it launched. A condition, not the end of the operation: it holds once the work session is named, or the Create ended without a name. Bounded by the probe timeout, real time."

	self workbench system poller
		waitUntil: [ anOperation workSession id notNil or: [ anOperation isEndSettled ] ]
		timeout: self workbench settings probeTimeout.
	^ anOperation
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> useAgentNamed: aName in: aRequest [
	"The request refuses, with the reason, an agent the workbench does not offer."

	^ aRequest
		useAgentKindChoice: (self agentChoices
				at: aName asString
				ifAbsent: [ ^ self error: 'the agent is one of ' , (', ' join: self agentChoices keys) ])
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> useRunModeNamed: aName in: aRequest [
	"The request refuses, with the reason, a run mode the agent cannot run in."

	^ aRequest
		useRunModeChoice: (self runModeChoices
				at: aName asString
				ifAbsent: [ ^ self
						error: 'the run mode is one of ' , (', ' join: self runModeChoices keys) ])
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> windowDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Window';
		accessor: #window;
		comment: 'gtWindow: the image opens a GT window; windowLater: a GT VM without a window, Open a GT window opens one later; headless: never a window. By default as the profile says. An agent through ACP without a window: its permission prompts and questions wait for a person in the workbench (Answer the agent) or in a GT window, unless the agent never asks (a permission mode or approval policy that never asks).'
]
