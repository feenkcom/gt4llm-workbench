"
I am announced by a GtLTranscript after it read more of its file: its turns were added or changed.
"
Class {
	#name : 'GtLTranscriptRead',
	#superclass : 'Announcement',
	#instVars : [
		'transcript'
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
GtLTranscriptRead >> transcript [
	^ transcript
]

{ #category : 'accessing' }
GtLTranscriptRead >> transcript: aTranscript [
	transcript := aTranscript
]
