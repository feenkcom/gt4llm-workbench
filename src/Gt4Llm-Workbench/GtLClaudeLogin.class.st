"
I am the login of Claude Code into the Claude folder the agent of a spec runs with.

{{gtMethod:GtLClaudeLogin>>#open}} writes a script under the workbench's root (claude-logins), only where the workbench image may write there ({{gtMethod:GtLClaudeLogin>>#refusal}}), and runs it in a terminal of the workbench's terminal application, where the user types /login once. The script runs the claude executable of the spec's agent kind with the agent's HOME and, for a folder other than Claude's default, CLAUDE_CONFIG_DIR, so the login lands in the folder the work sessions use whatever the terminal's own HOME or shell profile say. The folder is shared by the work sessions that use it. I do not check whether the login worked: the user sees it in the terminal.

A request gives me for the form's Log in ({{gtMethod:GtLWorkSessionRequest>>#claudeLogin}}), and the workbench agent for the workbench's actions menu ({{gtMethod:GtLWorkbenchAgent>>#claudeLogin}}); both offer me only for a setup that offers a login: None, never Bedrock. My Script view shows what the terminal runs.
"
Class {
	#name : 'GtLClaudeLogin',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'spec'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeLogin class >> workbench: aWorkbench spec: aSpec [
	"The login into the Claude folder the agent of aSpec runs with, with the agent kind aSpec has."

	^ self new setWorkbench: aWorkbench spec: aSpec
]

{ #category : 'accessing' }
GtLClaudeLogin >> agentKind [
	^ spec agentKind
]

{ #category : 'accessing' }
GtLClaudeLogin >> directory [
	"The terminal application keeps its log under my directory's logs."

	^ workbench layout root / 'claude-logins'
]

{ #category : 'accessing' }
GtLClaudeLogin >> folderName [
	"The folder the work session's Claude Code runs with (GtLClaudeCodeAgentKind>>#claudeFolderFor:in:)."

	^ (self agentKind claudeFolderFor: spec in: workbench) fullName
]

{ #category : 'views' }
GtLClaudeLogin >> gtScriptFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Script';
		priority: 10;
		question: 'What does the login terminal run, with which Claude folder and variables?';
		text: [ self scriptText ]
]

{ #category : 'actions' }
GtLClaudeLogin >> open [
	"Signals the refusal where this workbench image may not write the root, else writes the script and opens its terminal. No check of the login state: the user sees it in the terminal."

	self refusal ifNotNil: [ :aReason | ^ self error: aReason ].
	workbench system host
		ensureFolder: self directory;
		write: self scriptText to: self scriptFile.
	workbench system host processes
		spawnDetached: (workbench terminalApplication
				commandToOpen: self scriptFile
				titled: 'Claude login: ' , self folderName
				colored: nil
				in: self).
	^ self
]

{ #category : 'printing' }
GtLClaudeLogin >> printOn: aStream [
	aStream
		nextPutAll: 'Claude login to ';
		nextPutAll: self folderName
]

{ #category : 'accessing' }
GtLClaudeLogin >> refusal [
	"Why open writes no script and opens no terminal, or nil: the script goes under the workbench's root, which only a workbench image that may write there writes (GtLWorkbench>>#mayWrite)."

	^ workbench mayWrite ifTrue: [ nil ] ifFalse: [ workbench readOnlyRefusal ]
]

{ #category : 'accessing' }
GtLClaudeLogin >> scriptFile [
	^ self directory
		/ ('login-' , ((SHA256 hashMessage: self folderName) hex first: 12) , '.sh')
]

{ #category : 'accessing' }
GtLClaudeLogin >> scriptText [
	"The login script in the host's shell (GtLShellDialect>>loginScriptSaying:running:)."

	| aShell |
	aShell := workbench system host shell.
	^ aShell
		loginScriptSaying: 'Type /login to log Claude Code in to ' , self folderName
		running: (self agentKind setup
				shellPrefixWith: self agentKind environmentEntries , self sessionEntries
				in: aShell) , (aShell quoted: self agentKind executable)
]

{ #category : 'accessing' }
GtLClaudeLogin >> sessionEntries [
	"HOME and CLAUDE_CONFIG_DIR as the work session's agent gets them, so the login lands in its folder whatever the terminal's own HOME or shell profile say; the setup's own folder it sets itself."

	| anEnvironment |
	anEnvironment := workbench resolvedAgentEnvironmentFor: spec.
	^ ((self agentKind setup claudeFolder
		ifNil: [ #('HOME' 'CLAUDE_CONFIG_DIR') ]
		ifNotNil: [ #('HOME') ]) select: [ :each | anEnvironment includesKey: each ])
		collect: [ :each | each -> (anEnvironment at: each) ]
]

{ #category : 'initialization' }
GtLClaudeLogin >> setWorkbench: aWorkbench spec: aSpec [
	workbench := aWorkbench.
	spec := aSpec
]
