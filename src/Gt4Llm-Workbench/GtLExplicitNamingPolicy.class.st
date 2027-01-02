"
I am the naming policy of a work session whose folder name the user gave, in the New session form or through the workbench MCP tools.

A name has only lower-case letters a-z, digits and - ({{gtMethod:GtLExplicitNamingPolicy class>>#problemsOfFolderName:}}, the rule of shared agent folder and memory folder names too), does not start or end with -, and has at most 64 characters: Claude Code turns the other characters of an agent folder's path into - for its project folder, and a case-insensitive volume makes Foo and foo one folder, so other names could let two agent folders share their transcripts ({{gtMethod:GtLExplicitNamingPolicy class>>#allowedCharacters}}). I refuse a name whose session folder exists already, also as a folder whose name differs only in case or gives Claude Code the same project ({{gtMethod:GtLWorkbenchLayout>>#folderLike:for:}}); {{gtClass:GtLNewAgentFolderPolicy}} refuses one whose agent folder exists.

I try only that name, never another: when another work session holds it, the plan of Create is refused; when its folder was made after the plan was made, the submit is refused, or the folder step fails, before anything of the work session exists.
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

{ #category : 'validating' }
GtLExplicitNamingPolicy class >> isFolderName: aString [
	^ (self problemsOfFolderName: aString) isEmpty
]

{ #category : 'persistence' }
GtLExplicitNamingPolicy class >> jsonType [
	^ 'folderName'
]

{ #category : 'accessing' }
GtLExplicitNamingPolicy class >> maxSize [
	^ 64
]

{ #category : 'validating' }
GtLExplicitNamingPolicy class >> problemsOfFolderName: aString [
	"Why aString cannot name a folder the workbench makes by a name: a session folder with its new agent folder, a shared agent folder or a memory folder. Lower-case letters a-z, digits and - (allowedCharacters), not - first or last, at most maxSize characters: no two such names are one folder on a case-insensitive volume or one project of Claude Code."

	| theProblems |
	aString isEmpty ifTrue: [ ^ {'it needs at least one character'} ].
	theProblems := OrderedCollection new.
	(aString allSatisfy: [ :each | self allowedCharacters includes: each ])
		ifFalse: [ theProblems
				add: aString printString , ' may only have lower-case letters a-z, digits and -' ].
	(aString first = $- or: [ aString last = $- ])
		ifTrue: [ theProblems add: 'it cannot start or end with -' ].
	aString size > self maxSize
		ifTrue: [ theProblems
				add: 'it has ' , aString size printString , ' characters, at most '
						, self maxSize printString ].
	^ theProblems asArray
]

{ #category : 'accessing' }
GtLExplicitNamingPolicy >> folderName [
	^ folderName
]

{ #category : 'naming' }
GtLExplicitNamingPolicy >> folderNameFor: aTitle in: aLayout environment: anEnvironment taken: aBlock [
	"One attempt: a name other than the one the user gave is never tried. A folder of that name made after the plan was made refuses the submit, or fails the folder step, which makes the folder exclusively, before anything of the work session exists."

	(aBlock value: folderName)
		ifTrue: [ self error: 'another work session is named ' , folderName ].
	^ folderName
]

{ #category : 'accessing' }
GtLExplicitNamingPolicy >> label [
	^ 'folder ' , folderName
]

{ #category : 'validating' }
GtLExplicitNamingPolicy >> nameProblems [
	^ self class problemsOfFolderName: folderName
]

{ #category : 'validating' }
GtLExplicitNamingPolicy >> problemsFor: aRequest [
	^ self nameProblems ifEmpty: [ self sessionFolderProblemsFor: aRequest ]
]

{ #category : 'converting' }
GtLExplicitNamingPolicy >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	folderName := self string: 'folderName' in: aDictionary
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

{ #category : 'converting' }
GtLExplicitNamingPolicy >> writeSpecParametersTo: aDictionary [
	super writeSpecParametersTo: aDictionary.
	aDictionary at: 'folderName' put: folderName
]
