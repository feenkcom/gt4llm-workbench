"
I am announced by a work session's chat source ({{gtMethod:GtLWorkSessionChatSource>>#announcer}}) when the work session's last answer is another, its text or its turn ({{gtMethod:GtLWorkSession>>#lastAnswer}}): the Last answer view ({{gtMethod:GtLWorkSession>>#gtLastAnswerFor:}}) updates then, and only then.
"
Class {
	#name : 'GtLLastAnswerChanged',
	#superclass : 'Announcement',
	#instVars : [
		'workSession'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLLastAnswerChanged >> workSession [
	^ workSession
]

{ #category : 'accessing' }
GtLLastAnswerChanged >> workSession: aWorkSession [
	workSession := aWorkSession
]
