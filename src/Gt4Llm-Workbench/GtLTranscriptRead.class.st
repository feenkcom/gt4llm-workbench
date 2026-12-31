"
I am announced by a {{gtClass:GtLTranscript}} after a read that found more of its file: its chat and its activity grew.

isRestart says whether the file was read again from its start because it was replaced or got shorter, so the chat and the activity were built again. A work session's views hear the work session's own announcement ({{gtClass:GtLWorkSessionChanged}}).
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
