"
I am one line of the workbench's Restore view ({{gtMethod:GtLWorkbench>>#gtRestoreFor:}}): one conversation of a work session, with what it is about and the line that resumes it in a terminal.

The Restore view lists every conversation of every work session, so that a user can continue any of them by hand. What it is about is the title the agent or the user gave the conversation, else the work session's title; the resume line comes from the work session's launch mode, and the transcript is the agent's file of the conversation.
"
Class {
	#name : 'GtLRestoreEntry',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'conversation'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLRestoreEntry class >> workSession: aWorkSession conversation: aConversation [
	^ self new setWorkSession: aWorkSession conversation: aConversation
]

{ #category : 'accessing' }
GtLRestoreEntry >> about [
	"The title the agent or the user gave the conversation in the transcript, else the title the user typed for the work session."

	| anActivity |
	anActivity := conversation activity.
	^ (anActivity customTitle ifNil: [ anActivity aiTitle ])
		ifNil: [ workSession title ifNil: [ '' ] ]
]

{ #category : 'accessing' }
GtLRestoreEntry >> conversation [
	^ conversation
]

{ #category : 'actions' }
GtLRestoreEntry >> copyResumeLine [
	Clipboard clipboardText: self resumeLine
]

{ #category : 'printing' }
GtLRestoreEntry >> printOn: aStream [
	aStream
		nextPutAll: self title;
		nextPutAll: ': ';
		nextPutAll: conversation conversationId asString
]

{ #category : 'accessing' }
GtLRestoreEntry >> resumeLine [
	^ (workSession launchMode resumeLineFor: conversation in: workSession)
		ifNil: [ '' ]
]

{ #category : 'initialization' }
GtLRestoreEntry >> setWorkSession: aWorkSession conversation: aConversation [
	workSession := aWorkSession.
	conversation := aConversation
]

{ #category : 'accessing' }
GtLRestoreEntry >> title [
	^ workSession title ifNil: [ workSession name ]
]

{ #category : 'accessing' }
GtLRestoreEntry >> transcriptText [
	^ conversation transcriptFile
		ifNil: [ '' ]
		ifNotNil: [ :aFile | aFile fullName ]
]

{ #category : 'accessing' }
GtLRestoreEntry >> workSession [
	^ workSession
]
