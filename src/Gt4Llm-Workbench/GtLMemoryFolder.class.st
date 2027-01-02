"
I am one shared memory folder of Claude Code, as the workbench lists it ({{gtMethod:GtLWorkbench>>#memoryFolders}}): the folder, the files Claude Code kept in it (its index MEMORY.md first) and the work sessions whose memory it is, also through a link, named by title and name ({{gtMethod:GtLWorkSession>>#titleAndName}}).

The root's memory folders are under memories and named by their names; a folder elsewhere is named by its path. The launch that first uses a folder makes it ({{gtMethod:GtLClaudeCodeAgentKind>>#prepareAgentFolderFor:in:}}); the workbench never deletes one.

{{gtExample:GtLWorkbenchMemoryExamples>>#memoryFoldersListTheirUsers}}
"
Class {
	#name : 'GtLMemoryFolder',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLMemoryFolder class >> directory: aDirectory workbench: aWorkbench [
	^ self new setDirectory: aDirectory workbench: aWorkbench
]

{ #category : 'accessing' }
GtLMemoryFolder class >> indexFileName [
	^ 'MEMORY.md'
]

{ #category : 'accessing' }
GtLMemoryFolder >> directory [
	^ directory
]

{ #category : 'accessing' }
GtLMemoryFolder >> files [
	"What Claude Code keeps here: MEMORY.md, the index it loads at each start, then the topic files it reads on demand; none before the first run saved something."

	| theFiles |
	directory isDirectory ifFalse: [ ^ #() ].
	theFiles := directory files sorted: [ :a :b | a basename <= b basename ].
	^ (theFiles select: [ :each | each basename = self class indexFileName ])
		, (theFiles reject: [ :each | each basename = self class indexFileName ])
]

{ #category : 'printing' }
GtLMemoryFolder >> filesText [
	| theFiles |
	directory exists
		ifFalse: [ ^ 'not made yet: the first run that uses it makes it' ].
	theFiles := self files.
	^ theFiles
		ifEmpty: [ 'empty' ]
		ifNotEmpty: [ theFiles size printString
				, (theFiles size = 1 ifTrue: [ ' file' ] ifFalse: [ ' files' ]) ]
]

{ #category : 'views' }
GtLMemoryFolder >> gtMemoryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Memory';
		priority: 5;
		question: 'What has Claude Code kept in this memory folder: its index MEMORY.md, loaded at each start, and the topic files?';
		items: [ self files ];
		column: 'File'
			text: [ :each | each basename ]
			width: 200;
		column: 'Size'
			text: [ :each | each size printString , ' bytes' ]
			width: 90;
		column: 'First line'
			text: [ :each | 
				[ (each contents lines ifEmpty: [ #('') ]) first ]
					on: Error
					do: [ :anError | anError return: '' ] ];
		send: [ :each | each ]
]

{ #category : 'views' }
GtLMemoryFolder >> gtUsersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Used by';
		priority: 10;
		question: 'Which work sessions keep their Claude Code memory in this folder?';
		items: [ self workSessions ];
		column: 'Work session'
			text: [ :each | each titleAndName ]
			width: 220;
		column: 'Agent folder'
			text: [ :each | 
				each agentFolder
					ifNil: [ '' ]
					ifNotNil: [ :aFolder | aFolder directory fullName ] ];
		send: [ :each | each ]
]

{ #category : 'testing' }
GtLMemoryFolder >> isNamed [
	"Whether I am one of the root's memory folders, <root>/memories/<name>, which a work session names by its name."

	^ workbench layout isMemoryFolderOfTheRoot: directory
]

{ #category : 'accessing' }
GtLMemoryFolder >> name [
	"A memory folder of the root by its name, another by its path."

	^ self isNamed ifTrue: [ directory basename ] ifFalse: [ directory fullName ]
]

{ #category : 'printing' }
GtLMemoryFolder >> printOn: aStream [
	aStream
		nextPutAll: 'Memory folder ';
		nextPutAll: self name
]

{ #category : 'initialization' }
GtLMemoryFolder >> setDirectory: aDirectory workbench: aWorkbench [
	directory := aDirectory.
	workbench := aWorkbench
]

{ #category : 'printing' }
GtLMemoryFolder >> usersText [
	| theNames |
	theNames := self workSessions collect: [ :each | each titleAndName ].
	^ theNames ifEmpty: [ 'no work session' ] ifNotEmpty: [ ', ' join: theNames ]
]

{ #category : 'accessing' }
GtLMemoryFolder >> workSessions [
	"The work sessions whose Claude Code memory is this folder, also named through a link."

	| aLayout aReal |
	aLayout := workbench layout.
	aReal := aLayout realFileOf: directory.
	^ workbench workSessions
		select: [ :each | 
			(each spec agentKind ifNotNil: [ :aKind | aKind sharedMemoryPath ])
				ifNil: [ false ]
				ifNotNil: [ :aPath | (aLayout realFileOf: (aLayout fileAt: aPath)) = aReal ] ]
]
