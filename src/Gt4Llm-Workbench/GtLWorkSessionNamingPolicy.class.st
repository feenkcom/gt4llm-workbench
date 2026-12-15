"
I name new work session folders <prefix>-<yyyymmdd>-<hhmm>-<4 base-36 characters> (prefix session), whatever the title: the title a user gives, or the one Claude gives the conversation, is shown in the lists, never used for the folder. The folder is created with an exclusive mkdir, and a new name is tried on collision. A client policy subclasses me and overrides candidateNameFor:in:attempt:, which still gets the title.
"
Class {
	#name : 'GtLWorkSessionNamingPolicy',
	#superclass : 'GtLWorkbenchStrategy',
	#instVars : [
		'prefix'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'naming' }
GtLWorkSessionNamingPolicy >> candidateNameFor: aTitle in: anEnvironment [
	"aTitle is for client policies: the default name never depends on it."

	^ self prefix , '-'
		, (anEnvironment idGenerator newSessionSuffixAt: anEnvironment now)
]

{ #category : 'naming' }
GtLWorkSessionNamingPolicy >> candidateNameFor: aTitle in: anEnvironment attempt: anAttempt [
	"A random short id is new on each attempt."

	^ self candidateNameFor: aTitle in: anEnvironment
]

{ #category : 'naming' }
GtLWorkSessionNamingPolicy >> createDirectoryFor: aTitle in: aLayout environment: anEnvironment [
	"Every retry asks for a new name: the attempt number is part of it where the name itself would repeat."

	1
		to: 10
		do: [ :anAttempt | 
			| aDirectory |
			aDirectory := aLayout sessionsDirectory
					/ (self
							candidateNameFor: aTitle
							in: anEnvironment
							attempt: anAttempt).
			(aLayout createExclusively: aDirectory) ifTrue: [ ^ aDirectory ] ].
	self error: 'no free session name for ' , aTitle printString
]

{ #category : 'accessing' }
GtLWorkSessionNamingPolicy >> defaultPrefix [
	^ 'session'
]

{ #category : 'accessing' }
GtLWorkSessionNamingPolicy >> folderName [
	"The name of the folder I make, when it is known before Create."

	^ nil
]

{ #category : 'accessing' }
GtLWorkSessionNamingPolicy >> label [
	^ self prefix , '-<yyyymmdd>-<hhmm>-<4 base-36 characters>'
]

{ #category : 'accessing' }
GtLWorkSessionNamingPolicy >> prefix [
	^ prefix ifNil: [ self defaultPrefix ]
]

{ #category : 'accessing' }
GtLWorkSessionNamingPolicy >> prefix: aString [
	prefix := aString
]
