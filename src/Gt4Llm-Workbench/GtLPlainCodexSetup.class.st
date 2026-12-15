"
I run Codex with its own login in my Codex home: Log in runs codex login there once (loginIn:), and a note says when the home has no auth.json yet. Only the existence of auth.json is checked, never its contents.
"
Class {
	#name : 'GtLPlainCodexSetup',
	#superclass : 'GtLCodexSetup',
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'form' }
GtLPlainCodexSetup class >> formLabel [
	<gtLWorkbenchFormChoice: 20>
	^ 'Codex login'
]

{ #category : 'persistence' }
GtLPlainCodexSetup class >> jsonType [
	^ 'plain'
]

{ #category : 'accessing' }
GtLPlainCodexSetup >> formChoice [
	^ #plain
]

{ #category : 'actions' }
GtLPlainCodexSetup >> loginIn: aWorkbench [
	"Opens a terminal running codex login with my Codex home; the home is shared by the work sessions that use it."

	^ (GtLCodexLogin
		workbench: aWorkbench
		agentKind: (GtLCodexAgentKind new
				setup: self;
				yourself)) open
]

{ #category : 'validating' }
GtLPlainCodexSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	"Only whether auth.json exists: the workbench never reads it."

	((self codexHomeIn: aWorkbench agentHome) / 'auth.json') exists
		ifTrue: [ ^ #() ].
	^ {'Codex is not logged in to '
			, (self codexHomeIn: aWorkbench agentHome) fullName
			, ' (no auth.json): Log in runs codex login there once'}
]

{ #category : 'testing' }
GtLPlainCodexSetup >> offersLogin [
	^ true
]

{ #category : 'accessing' }
GtLPlainCodexSetup >> shortLabel [
	^ 'Codex login'
]
