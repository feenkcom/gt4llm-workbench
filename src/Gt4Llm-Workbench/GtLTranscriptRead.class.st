"
I am announced by a {{gtClass:GtLTranscript}} after a read that found more of its file: its turns were added or changed.

isRestart says whether the file was read again from its start because it was replaced or got shorter, so the activity was built again. A Chat that shows a transcript alone listens for me ({{gtClass:GtLTranscriptOnlyChatSource}}). A work session's Chat hears the work session's own announcement instead.
"
Class {
	#name : 'GtLTranscriptRead',
	#superclass : 'Announcement',
	#instVars : [
		'transcript',
		'isRestart'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLTranscriptRead >> aspect [
	^ #activity
]

{ #category : 'accessing' }
GtLTranscriptRead >> isRestart [
	"Whether the read started again from the file's start: the file was replaced or got shorter, and the activity was read again."

	^ isRestart ifNil: [ false ]
]

{ #category : 'accessing' }
GtLTranscriptRead >> isRestart: aBoolean [
	isRestart := aBoolean
]

{ #category : 'accessing' }
GtLTranscriptRead >> transcript [
	^ transcript
]

{ #category : 'accessing' }
GtLTranscriptRead >> transcript: aTranscript [
	transcript := aTranscript
]
