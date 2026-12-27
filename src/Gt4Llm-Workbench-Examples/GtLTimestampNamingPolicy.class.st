"
I am a naming policy of work session folders for examples, shaped as a client's: `<prefix><unix seconds>`.

I am a {{gtClass:GtLWorkSessionNamingPolicy}} whose name comes from the environment's clock ({{gtMethod:GtLTimestampNamingPolicy>>#candidateNameFor:in:}}); the folder is still created exclusively, and since the time repeats within one second, a second attempt adds its number ({{gtMethod:GtLTimestampNamingPolicy>>#candidateNameFor:in:attempt:}}). So examples show that a naming policy a client adds works with the workbench's create. Used by {{gtClass:GtLWorkbenchLifecycleExamples}} and {{gtMethod:GtLWorkbenchNamingExamples>>#anExplicitFolderNameWinsOverAClientNamingPolicy}}.
"
Class {
	#name : 'GtLTimestampNamingPolicy',
	#superclass : 'GtLWorkSessionNamingPolicy',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'persistence' }
GtLTimestampNamingPolicy class >> jsonType [
	^ 'timestamp'
]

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
