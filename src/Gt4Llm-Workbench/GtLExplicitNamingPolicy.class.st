"
I name the folder of one work session as the user asked, in the New session form or through the launch tool. I am made from the request's folder name and never stored in a profile. I refuse a name that is unsafe for the file system or for Claude's project folders, and one whose session folder exists already (GtLNewAgentFolderPolicy refuses one whose agent folder exists); the folder is created exclusively, once, so one created meanwhile fails Create before anything exists.
"
Class {
	#name : 'GtLExplicitNamingPolicy',
	#superclass : 'GtLWorkSessionNamingPolicy',
	#instVars : [
		'folderName'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLExplicitNamingPolicy class >> allowedCharacters [
	"Claude's project folder of an agent folder replaces / \ : . _ by -, and a case-insensitive volume (APFS by default) makes Foo and foo one folder: other characters would let two agent folders share their transcripts."

	^ 'abcdefghijklmnopqrstuvwxyz0123456789-'
]

{ #category : 'instance creation' }
GtLExplicitNamingPolicy class >> folderName: aString [
	^ self new setFolderName: aString
]

{ #category : 'accessing' }
GtLExplicitNamingPolicy class >> maxSize [
	^ 64
]

{ #category : 'naming' }
GtLExplicitNamingPolicy >> createDirectoryFor: aTitle in: aLayout environment: anEnvironment [
	"One attempt: a name other than the one the user gave is never tried."

	| aDirectory |
	aDirectory := aLayout sessionsDirectory / folderName.
	(aLayout createExclusively: aDirectory)
		ifFalse: [ self error: 'the session folder ' , folderName , ' exists already' ].
	^ aDirectory
]

{ #category : 'accessing' }
GtLExplicitNamingPolicy >> folderName [
	^ folderName
]

{ #category : 'accessing' }
GtLExplicitNamingPolicy >> label [
	^ 'folder ' , folderName
]

{ #category : 'validating' }
GtLExplicitNamingPolicy >> nameProblems [
	| theProblems |
	theProblems := OrderedCollection new.
	folderName isEmpty ifTrue: [ ^ {'it needs at least one character'} ].
	(folderName allSatisfy: [ :each | self class allowedCharacters includes: each ])
		ifFalse: [ theProblems
				add: folderName printString , ' may only have lower-case letters a-z, digits and -' ].
	(folderName first = $- or: [ folderName last = $- ])
		ifTrue: [ theProblems add: 'it cannot start or end with -' ].
	folderName size > self class maxSize
		ifTrue: [ theProblems
				add: 'it has ' , folderName size printString , ' characters, at most '
						, self class maxSize printString ].
	^ theProblems asArray
]

{ #category : 'validating' }
GtLExplicitNamingPolicy >> problemsFor: aRequest [
	^ self nameProblems ifEmpty: [ self sessionFolderProblemsFor: aRequest ]
]

{ #category : 'validating' }
GtLExplicitNamingPolicy >> sessionFolderProblemsFor: aRequest [
	| aLayout |
	aLayout := aRequest workbench layout.
	^ (aLayout folderLike: aLayout sessionsDirectory / folderName for: aRequest)
		ifNil: [ #() ]
		ifNotNil: [ :aFolder | 
			{'a session folder sessions/' , aFolder basename
					, ' exists already: choose another name'} ]
]

{ #category : 'initialization' }
GtLExplicitNamingPolicy >> setFolderName: aString [
	folderName := aString
]
