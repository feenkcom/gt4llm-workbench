"
I am the login of Codex into the Codex home of a sign-in type.

{{gtMethod:GtLCodexLogin>>#open}} writes a script under the workbench's root (codex-logins), only where the workbench image may write there ({{gtMethod:GtLCodexLogin>>#refusal}}), and runs it in a terminal of the workbench's terminal application: the agent kind's codex login with that CODEX_HOME. The home is shared by the work sessions that use it; I do not check whether the login worked. {{gtMethod:GtLCodexSetup>>#loginFor:in:}} gives me, and the form offers me only for {{gtClass:GtLPlainCodexSetup}}. My Script view shows what the terminal runs.
"
Class {
	#name : 'GtLCodexLogin',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'agentKind'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLCodexLogin class >> workbench: aWorkbench agentKind: aCodexAgentKind [
	^ self new setWorkbench: aWorkbench agentKind: aCodexAgentKind
]

{ #category : 'accessing' }
GtLCodexLogin >> agentKind [
	^ agentKind
]

{ #category : 'accessing' }
GtLCodexLogin >> directory [
	"The terminal application keeps its log under my directory's logs."

	^ workbench layout root / 'codex-logins'
]

{ #category : 'views' }
GtLCodexLogin >> gtScriptFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Script';
		priority: 10;
		question: 'What does the login terminal run, with which Codex home?';
		text: [ self scriptText ]
]

{ #category : 'accessing' }
GtLCodexLogin >> homeName [
	^ agentKind setup codexHome ifNil: [ '~/.codex' ]
]

{ #category : 'actions' }
GtLCodexLogin >> open [
	"Signals the refusal where this workbench image may not write the root, else writes the script and opens its terminal. No check of the login state: the user sees it in the terminal."

	self refusal ifNotNil: [ :aReason | ^ self error: aReason ].
	workbench system host
		ensureFolder: self directory;
		write: self scriptText to: self scriptFile.
	workbench system host processes
		spawnDetached: (workbench terminalApplication
				commandToOpen: self scriptFile
				titled: 'Codex login: ' , self homeName
				colored: nil
				in: self).
	^ self
]

{ #category : 'printing' }
GtLCodexLogin >> printOn: aStream [
	aStream
		nextPutAll: 'Codex login to ';
		nextPutAll: self homeName
]

{ #category : 'accessing' }
GtLCodexLogin >> refusal [
	"Why open writes no script and opens no terminal, or nil: the script goes under the workbench's root, which only a workbench image that may write there writes (GtLWorkbench>>#mayWrite)."

	^ workbench mayWrite ifTrue: [ nil ] ifFalse: [ workbench readOnlyRefusal ]
]

{ #category : 'accessing' }
GtLCodexLogin >> scriptFile [
	^ self directory
		/ ('login-' , ((SHA256 hashMessage: self homeName) hex first: 12) , '.sh')
]

{ #category : 'accessing' }
GtLCodexLogin >> scriptText [
	"The login script in the host's shell (GtLShellDialect>>loginScriptSaying:running:)."

	| aShell |
	aShell := workbench system host shell.
	^ aShell
		loginScriptSaying: 'Logging Codex in to ' , self homeName
		running: (agentKind shellPrefixIn: aShell) , (aShell quoted: agentKind executable)
				, ' login'
]

{ #category : 'initialization' }
GtLCodexLogin >> setWorkbench: aWorkbench agentKind: aCodexAgentKind [
	workbench := aWorkbench.
	agentKind := aCodexAgentKind
]
