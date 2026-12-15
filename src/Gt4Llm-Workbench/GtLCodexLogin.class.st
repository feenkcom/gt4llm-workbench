"
I am a login of Codex into the Codex home of a sign-in type: a script under the workbench's root that runs codex login with CODEX_HOME in a terminal of the workbench's terminal application. The home is shared by the work sessions that use it.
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
	"No check of the login state: the user sees it in the terminal."

	self directory ensureCreateDirectory.
	(GtLAtomicFile on: self scriptFile) write: self scriptText.
	workbench environment processRunner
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
GtLCodexLogin >> scriptFile [
	^ self directory
		/ ('login-' , ((SHA256 hashMessage: self homeName) hex first: 12) , '.sh')
]

{ #category : 'accessing' }
GtLCodexLogin >> scriptText [
	^ String
		streamContents: [ :aStream | 
			aStream
				nextPutAll: '#!/bin/sh';
				lf;
				nextPutAll: 'echo ';
				nextPutAll: (GtLCommand shellQuoted: 'Logging Codex in to ' , self homeName);
				lf;
				nextPutAll: 'exec ';
				nextPutAll: agentKind shellPrefix;
				nextPutAll: (GtLCommand shellQuoted: agentKind executable);
				nextPutAll: ' login';
				lf ]
]

{ #category : 'initialization' }
GtLCodexLogin >> setWorkbench: aWorkbench agentKind: aCodexAgentKind [
	workbench := aWorkbench.
	agentKind := aCodexAgentKind
]
