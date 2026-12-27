"
I am the sign-in type Codex login: Codex signs in with its own login in my Codex home, and the workbench passes the model and the reasoning effort.

Log in runs codex login in the home once ({{gtClass:GtLCodexLogin}}). A note says when the home has no auth.json yet; only the file's existence is checked, never its contents. My name in the form, in the setting codexSignInTypes and as a record type is plain.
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
