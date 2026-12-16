"
I am the launchWorkSession MCP tool: I create a work session from a profile and a first prompt, with optional changes of the profile's settings, and answer its summary at once.
"
Class {
	#name : 'GtLLaunchWorkSessionTool',
	#superclass : 'GtLWorkbenchTool',
	#category : 'Gt4Llm-Workbench-Manager',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Manager'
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
		comment: 'claude (Claude Code) or codex (Codex), instead of the profile''s agent, as listProfiles and listWorkSessions name them; the run mode, title, prompt, image, instructions, MCP servers and agent folder choice stay, the agent''s own settings are its defaults. For a profile without an agent, the agent runs in a terminal unless runMode says otherwise. Not with noAgent.';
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
							^ GtLWorkbenchToolProblem new
								errorMessage: 'launch argument ' , aKey , ' ' , aValue printString , ': ' , aReason;
								yourself ] ] ].
	^ nil
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> conflictIn: theArguments [
	"noAgent true with an agent or a run mode asks for two things: refused, before anything is created."

	(theArguments at: 'noAgent' ifAbsent: [ nil ]) = true ifFalse: [ ^ nil ].
	^ (#('agent' 'runMode')
		select: [ :each | (theArguments at: each ifAbsent: [ nil ]) notNil ])
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theKeys | 
			GtLWorkbenchToolProblem new
				errorMessage: 'launch arguments noAgent and ' , (' and ' join: theKeys)
						, ' exclude each other: noAgent true starts only the image';
				yourself ]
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
	^ 'Starts a new work session (its own GT image and agent) with the profile named by profileName (listProfiles names them; by default the quick-start profile) and the prompt as the agent''s first message. folderName names the session folder (by default session-<yyyymmdd>-<hhmm>-<4 base-36 characters>). Optional changes to the settings the profile fills: agent (claude for Claude Code, codex for Codex) and runMode (terminal or acp), applied first; setup (Smalltalk source run in the session image once it is ready; its answer replaces {setup} in the prompt, or is appended), window (gtWindow, windowLater: a GT VM that opens a window later, or headless; withGtWindow is its older true/false form), releaseTag, existingInstallation, existingAgentFolder, noAgent, instructions (the agent''s instructions file: CLAUDE.md for Claude Code, AGENTS.md for Codex), mcpPort, sendChangesAtStart (none, all, or a checkpoint name: the manager''s Epicea changes the new image applies once), continueConversation (the id of a conversation the agent keeps, such as one whose folder is gone: Claude Code''s is looked up only in the Claude folder the new work session runs with, the claudeFolder of its profile in listProfiles, and copied into the new agent folder; Codex resumes its own from its Codex home there; the agent continues it with the prompt). The Claude folder is the profile''s: choose the profile whose claudeFolder has the conversation. An agent through ACP without a window cannot show its permission prompts and questions: they wait until a person answers them in the workbench (Answer permission) or opens a GT window, so an unattended worker needs a profile whose agent never asks. Answers its summary at once; the session goes on in the background. A refused launch (capacity, ports, a problem of the settings) is an error with the reason. Then wait with waitUntilWorkSession agentState waitingForYou and read lastAnswer; ask the new agent in the prompt to end with the result you need.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> existingAgentFolderDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Existing agent folder';
		accessor: #existingAgentFolder;
		comment: 'Run the agent in this existing folder instead of a new one.'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> existingInstallationDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Existing installation';
		accessor: #existingInstallation;
		comment: 'Use the GT installation in this folder in place (it is never deleted).'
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

{ #category : 'accessing' }
GtLLaunchWorkSessionTool >> name [
	^ 'launchWorkSession'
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
	"The first prompt is not persisted as the title: it would win over the agent's rename. A refused create is an error with its reason, never the summary of a work session that does not exist. A launch argument the request cannot take is an error that names the argument, before anything is created."

	| theArguments aProfile aRequest |
	theArguments := aToolCall arguments.
	aProfile := self
			profileFrom: theArguments
			ifNone: [ :aName | ^ GtLMissingDomainObject new objectName: aName ].
	aRequest := self requestFrom: theArguments profile: aProfile.
	(self applyEditsFrom: theArguments to: aRequest)
		ifNotNil: [ :aProblem | ^ aProblem ].
	^ self outcomeOf: (self untilNamed: (self workbench create: aRequest))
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
		comment: 'The first message of the new agent.';
		beRequired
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
		comment: 'Use this GT release (e.g. v1.1.82) as the image.'
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> requestFrom: theArguments profile: aProfile [
	^ (GtLWorkSessionRequest workbench: self workbench profile: aProfile)
		prompt: (theArguments at: 'prompt');
		title: (theArguments at: 'title' ifAbsent: [ nil ]);
		folderName: (theArguments at: 'folderName' ifAbsent: [ nil ]);
		yourself
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> runModeChoices [
	"The runMode argument's values, and the run mode choice each one is (GtLWorkSessionRequest>>#useRunModeChoice:)."

	^ ({GtLTerminalLaunchMode.
		GtLAcpLaunchMode}
		collect: [ :each | each new formChoice asString -> each new formChoice ])
		asOrderedDictionary
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> runModeDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Run mode';
		accessor: #runMode;
		comment: 'terminal (the agent''s command line in a terminal window) or acp (inside the session image, in its ACP tab), instead of the profile''s; applied after agent. A run mode the agent cannot run in is refused with the reason. Not with noAgent.';
		propertyAt: 'enum' put: self runModeChoices keys asArray;
		yourself
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> sendChangesAtStartDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Send changes at start';
		accessor: #sendChangesAtStart;
		comment: 'none, all, or the name of a checkpoint of the manager: the manager''s Epicea changes (all, or those after the checkpoint) that the new image applies once at its first start.'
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
			put: [ :aRequest :aSource | aRequest runSetupSource: aSource thenPrompt: (self promptTemplateFor: aRequest prompt) ];
		at: 'withGtWindow'
			put: [ :aRequest :aBoolean | aRequest withGtWindow: aBoolean ];
		at: 'window' put: [ :aRequest :aKey | aRequest useWindowChoice: aKey ];
		at: 'releaseTag' put: [ :aRequest :aTag | aRequest useReleaseImage: aTag ];
		at: 'existingInstallation'
			put: [ :aRequest :aPath | aRequest useExistingInstallation: aPath ];
		at: 'existingAgentFolder'
			put: [ :aRequest :aPath | aRequest useExistingAgentFolder: aPath ];
		at: 'noAgent'
			put: [ :aRequest :aBoolean | aBoolean = true ifTrue: [ aRequest useNoAgent ] ];
		at: 'instructions'
			put: [ :aRequest :aString | aRequest useInstructionsText: aString ];
		at: 'mcpPort'
			put: [ :aRequest :aNumber | aRequest port: aNumber asNumber asInteger forService: 'mcp' ];
		at: 'sendChangesAtStart'
			put: [ :aRequest :aString | aRequest sendChangesAtStart: aString ];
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
		comment: 'Smalltalk source evaluated in the session image when it is ready, before the agent starts; its string answer replaces {setup} in the prompt (or is appended to it).'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> titleDescription [
	<magritteDescription>
	^ MAStringDescription new
		label: 'Title';
		accessor: #title;
		comment: 'The title of the work session; by default the first line of the prompt.'
]

{ #category : 'private' }
GtLLaunchWorkSessionTool >> untilNamed: anOperation [
	"The create runs in the background and names the work session in its first steps; the manager needs that id to wait on, list or shut down what it launched. Bounded by the probe timeout, real time."

	self workbench environment waiter
		waitUntil: [ anOperation isEnded or: [ anOperation workSession id notNil ] ]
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
		comment: 'gtWindow: the image opens a GT window; windowLater: a GT VM without a window, Open a GT window opens one later; headless: never a window. By default as the profile says; it wins over withGtWindow. An agent through ACP without a window: its permission prompts and questions wait for a person in the workbench (Answer permission) or in a GT window, unless the agent never asks (a permission mode or approval policy that never asks).'
]

{ #category : 'magritte' }
GtLLaunchWorkSessionTool >> withGtWindowDescription [
	<magritteDescription>
	^ MABooleanDescription new
		label: 'With GT window';
		accessor: #withGtWindow;
		comment: 'The older form of window: true is gtWindow, false is headless. By default as the profile says.'
]
