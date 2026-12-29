"
I am the rule that names the folder of a new work session: `session-<yyyymmdd>-<hhmm>-<4 base-36 characters>`, whatever its title.

The title (the user's, or the one the agent gives its conversation) is shown in the lists and never used for the folder, so a rename moves nothing. A profile holds its naming policy ({{gtMethod:GtLWorkbenchProfile>>#namingPolicy}}, me by default); a request whose user gave a folder name uses {{gtClass:GtLExplicitNamingPolicy}} instead.

The name is chosen when the plan of Create is made ({{gtMethod:GtLWorkSessionRequest>>#sessionNameNoting:}}), so the work session has its id from the first line of its Create: {{gtMethod:GtLWorkSessionNamingPolicy>>#folderNameFor:in:environment:taken:}} tries up to 10 candidates until one names no existing folder and no other work session of the workbench, and fails after that. The submit checks the name again and adds the row under one lock ({{gtMethod:GtLWorkbench>>#create:previewed:}}), and the folder step makes the folder exclusively. A client policy subclasses me and overrides {{gtMethod:GtLWorkSessionNamingPolicy>>#candidateNameFor:in:attempt:}}, which gets the title.
"
Class {
	#name : 'GtLWorkSessionNamingPolicy',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'prefix'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'persistence' }
GtLWorkSessionNamingPolicy class >> jsonRole [
	"A naming policy is a typed record of its own role, so a client's policy is a type of its own."

	^ #namingPolicy
]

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

{ #category : 'accessing' }
GtLWorkSessionNamingPolicy >> defaultPrefix [
	^ 'session'
]

{ #category : 'accessing' }
GtLWorkSessionNamingPolicy >> folderName [
	"The name of the folder I make, when it is known before Create."

	^ nil
]

{ #category : 'naming' }
GtLWorkSessionNamingPolicy >> folderNameFor: aTitle in: aLayout environment: anEnvironment taken: aBlock [
	"A name for a new session folder: the first candidate whose folder does not exist and that aBlock does not answer true for (a name another work session of the workbench has, whose folder its Create may not have made yet). Every attempt asks for a new name: the attempt number is part of it where the name itself would repeat."

	1
		to: 10
		do: [ :anAttempt |
			| aName |
			aName := self
					candidateNameFor: aTitle
					in: anEnvironment
					attempt: anAttempt.
			((aLayout sessionsDirectory / aName) exists or: [ aBlock value: aName ])
				ifFalse: [ ^ aName ] ].
	self error: 'no free session name for ' , aTitle printString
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

{ #category : 'converting' }
GtLWorkSessionNamingPolicy >> readSpecParameters: aDictionary [
	prefix := self string: 'prefix' in: aDictionary
]

{ #category : 'converting' }
GtLWorkSessionNamingPolicy >> writeSpecParametersTo: aDictionary [
	prefix ifNotNil: [ aDictionary at: 'prefix' put: prefix ]
]
