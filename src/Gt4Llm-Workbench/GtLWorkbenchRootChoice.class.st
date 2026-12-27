"
I decide the root (the folder) of the image's workbench, in one place.

The root is, in this order: the folder that the environment variable GTL_WORKBENCH_ROOT names at this image start, else the folder chosen in this image ({{gtMethod:GtLWorkbenchEnablement>>#chosenRoot}}, saved with the image), else the root of the code's layout ({{gtMethod:GtLWorkbenchLayout class>>#current}}, `~/gt/workbench` by default). {{gtMethod:GtLWorkbenchRootChoice>>#layout}} answers the code's layout on that root: whatever decides the root, the layout's other names stay. A folder that GTL_WORKBENCH_ROOT names but that may not be a root is skipped, and {{gtMethod:GtLWorkbenchRootChoice>>#originText}} says why.

I also judge a folder offered for the choice ({{gtMethod:GtLWorkbenchRootChoice>>#directoryOf:}}): it must be an absolute path (or `~/…` in the account's home), not a file, and not inside the sessions or agents folder of a workbench; otherwise I signal {{gtClass:GtLWorkbenchRootRefused}}. For the folder form I say what the folder holds: nothing yet, a workbench and its number of work sessions, or other files.
"
Class {
	#name : 'GtLWorkbenchRootChoice',
	#superclass : 'Object',
	#instVars : [
		'chosenRoot',
		'environmentVariables',
		'codeLayout'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchRootChoice class >> chosenRoot: aDirectoryOrNil environmentVariables: aDictionary codeLayout: aLayout [
	^ self new
		setChosenRoot: aDirectoryOrNil
		environmentVariables: aDictionary
		codeLayout: aLayout
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice class >> environmentVariableName [
	^ 'GTL_WORKBENCH_ROOT'
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> chosenRoot [
	^ chosenRoot
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> codeLayout [
	^ codeLayout
]

{ #category : 'judging' }
GtLWorkbenchRootChoice >> contentsTextOf: aDirectory [
	"What choosing aDirectory finds there, for the folder form: a new folder, a workbench and its number of work sessions, or other files."

	| aLayout aCount |
	aDirectory exists
		ifFalse: [ ^ 'a new folder: it is made, and the workbench starts there with no work sessions' ].
	aLayout := codeLayout withRoot: aDirectory.
	(self holdsAWorkbench: aLayout)
		ifTrue: [ aCount := self workSessionCountIn: aLayout.
			^ 'a workbench with ' , aCount printString
				, (aCount = 1 ifTrue: [ ' work session' ] ifFalse: [ ' work sessions' ]) ].
	^ aDirectory hasChildren
		ifTrue: [ 'a folder without a workbench: the workbench adds its files beside the ones there' ]
		ifFalse: [ 'an empty folder: the workbench starts there with no work sessions' ]
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> defaultRoot [
	"The root without a choice: that of the code's layout, ~/gt/workbench unless a client layout decides another."

	^ codeLayout root
]

{ #category : 'judging' }
GtLWorkbenchRootChoice >> directoryAtPath: aString [
	"An absolute path, or ~/… in the home of the account (homePath)."

	| aPath |
	aString ifEmpty: [ ^ GtLWorkbenchRootRefused signal: 'no folder given' ].
	aPath := (aString beginsWith: '~/')
			ifTrue: [ self homePath , (aString allButFirst: 1) ]
			ifFalse: [ aString ].
	(Path from: aPath) isAbsolute
		ifFalse: [ ^ GtLWorkbenchRootRefused
				signal: aString , ' is not an absolute path: a workbench folder starts with / or ~/' ].
	^ self referenceTo: aPath
]

{ #category : 'judging' }
GtLWorkbenchRootChoice >> directoryOf: aDirectoryOrPath [
	"aDirectoryOrPath as a folder reference, or GtLWorkbenchRootRefused when it may not be a root: not an absolute path, a file, or inside the work sessions or agent folders of a workbench."

	| aDirectory |
	aDirectory := aDirectoryOrPath isString
			ifTrue: [ self directoryAtPath: aDirectoryOrPath trimBoth ]
			ifFalse: [ aDirectoryOrPath ].
	(self refusalOf: aDirectory)
		ifNotNil: [ :aReason | ^ GtLWorkbenchRootRefused signal: aReason ].
	^ aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> environmentPath [
	"The path GTL_WORKBENCH_ROOT gives at this image start, trimmed, or nil."

	^ (environmentVariables
		at: self class environmentVariableName
		ifAbsent: [ nil ]) ifNotNil: [ :aPath | aPath trimBoth ifEmpty: [ nil ] ]
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> environmentRefusal [
	"Why the folder GTL_WORKBENCH_ROOT names is refused, or nil: the chosen folder or the default is used instead."

	^ self judgedEnvironmentPath value
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> environmentRoot [
	"The folder that GTL_WORKBENCH_ROOT names at this image start, judged like a typed folder; nil without the variable, and when it names a folder that may not be a root (environmentRefusal)."

	^ self judgedEnvironmentPath key
]

{ #category : 'views' }
GtLWorkbenchRootChoice >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		priority: 1;
		question: 'Which folder does the image''s workbench use, what decided it, and where is its workbench agent folder?';
		items: [ {'Folder in use' -> self root fullName.
				'Decided by' -> self originText.
				'Chosen in this image'
					-> (chosenRoot ifNil: [ 'none' ] ifNotNil: [ :aRoot | aRoot fullName ]).
				self class environmentVariableName
					-> (self environmentRoot ifNil: [ 'not set' ] ifNotNil: [ :aRoot | aRoot fullName ]).
				'Default of the code' -> self defaultRoot fullName.
				'Workbench agent folder' -> self layout workbenchAgentFolder fullName} ];
		column: 'Part'
			text: [ :each | each key ]
			width: 170;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'judging' }
GtLWorkbenchRootChoice >> holdsAWorkbench: aLayout [
	"Its settings, its lease or a work session: a workbench that never saved its settings and is not active still has its work sessions."

	^ aLayout settingsFile exists
		or: [ aLayout leaseFile exists or: [ (self workSessionCountIn: aLayout) > 0 ] ]
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> homePath [
	"The home of the account, for ~/ in a folder: HOME of the environment variables, else the image's home."

	^ (environmentVariables at: 'HOME' ifAbsent: [ nil ])
		ifNil: [ FileLocator home asFileReference fullName ]
]

{ #category : 'judging' }
GtLWorkbenchRootChoice >> judgedEnvironmentPath [
	"The folder of GTL_WORKBENCH_ROOT -> nil, or nil -> the reason it is refused; nil -> nil without the variable."

	| aPath |
	aPath := self environmentPath ifNil: [ ^ nil -> nil ].
	^ [ (self directoryOf: aPath) -> nil ]
		on: GtLWorkbenchRootRefused
		do: [ :aRefusal | aRefusal return: nil -> aRefusal messageText asString ]
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> layout [
	"The layout of the image's workbench: the code's layout, on the root that GTL_WORKBENCH_ROOT names, else on the chosen root, else as it is."

	^ codeLayout withRoot: self root
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> originText [
	"What decided the folder, in the user's words; a refused GTL_WORKBENCH_ROOT says why."

	| aText |
	self environmentRoot
		ifNotNil: [ ^ 'named by ' , self class environmentVariableName , ' at this image start' ].
	aText := chosenRoot
			ifNil: [ 'the default folder' ]
			ifNotNil: [ 'chosen in this image' ].
	^ self environmentRefusal
		ifNil: [ aText ]
		ifNotNil: [ :aReason | aText , '; ' , self class environmentVariableName , ' is refused: ' , aReason ]
]

{ #category : 'printing' }
GtLWorkbenchRootChoice >> printOn: aStream [
	aStream
		nextPutAll: 'Workbench folder ';
		nextPutAll: self root fullName;
		nextPutAll: ' (';
		nextPutAll: self originText;
		nextPut: $)
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> referenceTo: aPathString [
	"Paths resolve on the file system of the code's layout, so an example's choice never reaches the disk."

	^ codeLayout root fileSystem referenceTo: aPathString
]

{ #category : 'judging' }
GtLWorkbenchRootChoice >> refusalOf: aDirectory [
	(aDirectory exists and: [ aDirectory isDirectory not ])
		ifTrue: [ ^ aDirectory fullName , ' is a file, not a folder' ].
	^ (self workbenchHolding: aDirectory)
		ifNotNil: [ :aLayout | 
			aDirectory fullName
				, ' is inside the work sessions or agent folders of the workbench at '
				, aLayout root fullName ]
]

{ #category : 'accessing' }
GtLWorkbenchRootChoice >> root [
	^ self environmentRoot ifNil: [ chosenRoot ifNil: [ self defaultRoot ] ]
]

{ #category : 'initialization' }
GtLWorkbenchRootChoice >> setChosenRoot: aDirectoryOrNil environmentVariables: aDictionary codeLayout: aLayout [
	chosenRoot := aDirectoryOrNil.
	environmentVariables := aDictionary.
	codeLayout := aLayout
]

{ #category : 'judging' }
GtLWorkbenchRootChoice >> workSessionCountIn: aLayout [
	aLayout sessionsDirectory isDirectory ifFalse: [ ^ 0 ].
	^ (aLayout sessionsDirectory directories
		select: [ :each | aLayout isSessionDirectory: each ]) size
]

{ #category : 'judging' }
GtLWorkbenchRootChoice >> workbenchHolding: aDirectory [
	"The layout of a workbench whose sessions/ or agents/ folder is aDirectory or holds it, or nil: a work session's files are not a root."

	| aFolder |
	aFolder := aDirectory.
	[ aFolder isRoot ]
		whileFalse: [ | aLayout |
			aLayout := codeLayout withRoot: aFolder parent.
			((aFolder = aLayout sessionsDirectory
				or: [ aFolder = aLayout agentsDirectory ])
				and: [ self holdsAWorkbench: aLayout ]) ifTrue: [ ^ aLayout ].
			aFolder := aFolder parent ].
	^ nil
]
