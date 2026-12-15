"
I name folders as a client does: <prefix><unix seconds>, still created exclusively.
"
Class {
	#name : 'GtLTimestampNamingPolicy',
	#superclass : 'GtLWorkSessionNamingPolicy',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'naming' }
GtLTimestampNamingPolicy >> candidateNameFor: aTitle in: anEnvironment [
	^ self prefix , anEnvironment now asUnixTime printString
]

{ #category : 'naming' }
GtLTimestampNamingPolicy >> candidateNameFor: aTitle in: anEnvironment attempt: anAttempt [
	"Within one second the timestamp repeats: from the second attempt on, the attempt number makes the name new."

	| aName |
	aName := self candidateNameFor: aTitle in: anEnvironment.
	^ anAttempt = 1
		ifTrue: [ aName ]
		ifFalse: [ aName , '-' , anAttempt printString ]
]

{ #category : 'accessing' }
GtLTimestampNamingPolicy >> defaultPrefix [
	^ 'session_'
]

{ #category : 'accessing' }
GtLTimestampNamingPolicy >> label [
	^ self prefix , '<unix seconds>'
]
