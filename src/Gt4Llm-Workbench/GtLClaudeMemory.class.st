"
I am where Claude Code keeps its memory for the runs of one work session: Claude's default (the project folder of the agent folder in the Claude folder, or of the git repository the agent folder is in), a shared memory folder, or off ({{gtMethod:GtLClaudeMemory class>>#fromText:in:}} reads the three from a text: agentFolder, off, a name or an absolute path, the words in any case; no name is a memory word, and a file, the root or a path with ~ is refused, {{gtMethod:GtLClaudeMemory class>>#problemOfFolderText:}}).

A name is a folder under the root's memories folder ({{gtMethod:GtLWorkbenchLayout>>#memoriesDirectory}}); I keep the absolute path it names, with its links resolved ({{gtMethod:GtLWorkbenchLayout>>#realFileOf:}}), so a spec does not depend on the root later and one folder has one path. I am a setting of {{gtClass:GtLClaudeCodeSettings}}: a run passes my settings entries ({{gtMethod:GtLClaudeMemory>>#settingsEntries}}) in --settings in a Terminal and in the settings of the Claude Code options through ACP; Claude's default passes nothing.

{{gtExample:GtLWorkbenchMemoryExamples>>#memoryTextsNameAFolderAPathOrOff}}
"
Class {
	#name : 'GtLClaudeMemory',
	#superclass : 'Object',
	#instVars : [
		'place',
		'path'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeMemory class >> agentFolder [
	"Claude's default: the memory of the agent folder's project in the Claude folder, shared by every work session whose agent starts in that folder, or in that git repository."

	^ self new setPlace: #agentFolder path: nil
]

{ #category : 'texts' }
GtLClaudeMemory class >> agentFolderText [
	^ 'agentFolder'
]

{ #category : 'texts' }
GtLClaudeMemory class >> expectedText [
	^ 'agentFolder (Claude''s default), off, the name of a memory folder (lower-case letters a-z, digits and -) or an absolute path'
]

{ #category : 'instance creation' }
GtLClaudeMemory class >> folder: aPathString [
	"A shared memory folder, by its absolute path: every run that names it reads and writes the same memory."

	^ self new setPlace: #folder path: aPathString
]

{ #category : 'instance creation' }
GtLClaudeMemory class >> fromOptionValue: aString [
	"The value of the header's Memory option: agentFolder, off, or a memory folder's path."

	aString = self offText ifTrue: [ ^ self off ].
	((aString ifNil: [ '' ]) beginsWith: '/') ifTrue: [ ^ self folder: aString ].
	^ self agentFolder
]

{ #category : 'instance creation' }
GtLClaudeMemory class >> fromSpecDictionary: aDictionaryOrNil [
	"A spec without the key has Claude's default; a record that is not one of agentFolder, off or a folder with its path is refused with what it should be."

	| aPlace |
	aDictionaryOrNil ifNil: [ ^ self agentFolder ].
	aDictionaryOrNil isDictionary
		ifFalse: [ ^ self
				error: 'the memory record ' , aDictionaryOrNil printString
						, ' is not a record: {"place": "agentFolder"}, {"place": "off"} or {"place": "folder", "path": <an absolute path>}' ].
	aPlace := aDictionaryOrNil at: 'place' ifAbsent: [ self agentFolderText ].
	aPlace = 'off' ifTrue: [ ^ self off ].
	aPlace = 'folder'
		ifTrue: [ ^ ((aDictionaryOrNil at: 'path' ifAbsent: [ nil ]) isString
				and: [ (aDictionaryOrNil at: 'path') notEmpty ])
				ifTrue: [ self folder: (aDictionaryOrNil at: 'path') ]
				ifFalse: [ self
						error: 'the memory record ' , aDictionaryOrNil printString
								, ' names a folder without its path: {"place": "folder", "path": <an absolute path>}' ] ].
	aPlace = self agentFolderText ifTrue: [ ^ self agentFolder ].
	^ self
		error: 'the memory record ' , aDictionaryOrNil printString
				, ' names no place: agentFolder, off or folder'
]

{ #category : 'instance creation' }
GtLClaudeMemory class >> fromText: aString in: aLayout [
	"What a script, the MCP tool launchWorkSession and the workbench setting name: empty or agentFolder (in any case), Claude's default; off (in any case); a name, the memory folder <root>/memories/<name>; an absolute path, that folder, with . and .. taken away and every link resolved (GtLWorkbenchLayout>>#realFileOf:), so that one folder has one path. Signals an error that says what is expected otherwise."

	| aText |
	(self problemOfText: aString) ifNotNil: [ :aProblem | ^ self error: aProblem ].
	aText := (aString ifNil: [ '' ]) trimBoth.
	aText isEmpty ifTrue: [ ^ self agentFolder ].
	(self keywordOf: aText) = self agentFolderText ifTrue: [ ^ self agentFolder ].
	(self keywordOf: aText) = self offText ifTrue: [ ^ self off ].
	(GtLHost current isAbsolutePath: aText)
		ifTrue: [ ^ self
				folder: (aLayout realFileOf: (aLayout fileAt: aText) canonicalize) fullName ].
	^ self folder: (aLayout memoriesDirectory / aText) fullName
]

{ #category : 'texts' }
GtLClaudeMemory class >> keywordOf: aText [
	"The memory choice of Claude Code that aText names, ignoring case (agentFolder or off), or nil: Off is off."

	^ {self agentFolderText.
		self offText} detect: [ :each | each sameAs: aText ] ifNone: [ nil ]
]

{ #category : 'instance creation' }
GtLClaudeMemory class >> off [
	^ self new setPlace: #off path: nil
]

{ #category : 'texts' }
GtLClaudeMemory class >> offText [
	^ 'off'
]

{ #category : 'texts' }
GtLClaudeMemory class >> problemOfFolder: aDirectory [
	"Why aDirectory, the folder of a shared memory, cannot hold Claude Code's memory, or nil: the root of its file system, or a file."

	aDirectory isRoot
		ifTrue: [ ^ 'the shared memory folder ' , aDirectory fullName
				, ' is the root of the file system: name a memory folder or give another path' ].
	(aDirectory exists and: [ aDirectory isDirectory not ])
		ifTrue: [ ^ 'the shared memory folder ' , aDirectory fullName
				, ' is a file, not a folder: name a memory folder or give the path of a folder' ].
	^ nil
]

{ #category : 'texts' }
GtLClaudeMemory class >> problemOfFolderText: aText [
	"Why aText names no shared memory folder, a name or an absolute path, or nil (problemOfText:)."

	(self keywordOf: aText)
		ifNotNil: [ :aWord | 
			^ 'no memory folder ' , aText printString , ': ' , aWord
				, ' is a memory choice of its own, not the name of a folder' ].
	(GtLCodexSettings memoriesChoices
		detect: [ :each | each sameAs: aText ]
		ifNone: [ nil ])
		ifNotNil: [ :aWord | 
			^ 'no memory ' , aText printString , ': ' , aWord
				, ' is a choice of Codex''s memories, not of Claude Code''s memory, which takes '
				, self expectedText ].
	(aText beginsWith: '~')
		ifTrue: [ ^ 'no memory ' , aText printString
				, ': ~ is not expanded, the workbench stores absolute paths: write the folder''s absolute path' ].
	(GtLHost current isAbsolutePath: aText)
		ifTrue: [ ^ (aText allSatisfy: [ :each | each = $/ or: [ each = $. ] ])
				ifTrue: [ 'no memory folder ' , aText printString
						, ': the root of the file system cannot be a memory folder' ]
				ifFalse: [ nil ] ].
	(GtLExplicitNamingPolicy isFolderName: aText) ifTrue: [ ^ nil ].
	^ 'no memory ' , aText printString , ': ' , self expectedText
]

{ #category : 'texts' }
GtLClaudeMemory class >> problemOfText: aString [
	"Why a text names no memory of Claude Code, or nil: empty, agentFolder and off in any case, the name of a memory folder or an absolute path. A word that names a memory choice, of Claude Code or of Codex, in any case, is no folder's name; ~ is not expanded, since the workbench stores absolute paths; the root of the file system is no memory folder."

	| aText |
	aString ifNil: [ ^ nil ].
	aString isString
		ifFalse: [ ^ 'no memory ' , aString printString , ': a text is expected, '
				, self expectedText ].
	aText := aString trimBoth.
	(aText isEmpty or: [ (self keywordOf: aText) notNil ]) ifTrue: [ ^ nil ].
	^ self problemOfFolderText: aText
]

{ #category : 'comparing' }
GtLClaudeMemory >> = anObject [
	self == anObject ifTrue: [ ^ true ].
	self class = anObject class ifFalse: [ ^ false ].
	^ place = anObject place and: [ path = anObject path ]
]

{ #category : 'converting' }
GtLClaudeMemory >> asSpecDictionary [
	^ self isShared
		ifTrue: [ OrderedDictionary new
				at: 'place' put: place asString;
				at: 'path' put: path;
				yourself ]
		ifFalse: [ OrderedDictionary new
				at: 'place' put: place asString;
				yourself ]
]

{ #category : 'accessing' }
GtLClaudeMemory >> directoryIn: aWorkbench [
	"The shared memory folder on the workbench's file system; nil for Claude's default and off."

	^ self isShared ifTrue: [ aWorkbench layout fileAt: path ] ifFalse: [ nil ]
]

{ #category : 'comparing' }
GtLClaudeMemory >> hash [
	^ place hash bitXor: path hash
]

{ #category : 'testing' }
GtLClaudeMemory >> isClaudesDefault [
	^ place = #agentFolder
]

{ #category : 'testing' }
GtLClaudeMemory >> isNamedIn: aLayout [
	"Whether my folder is one of the root's memory folders, <root>/memories/<name> (GtLWorkbenchLayout>>#isMemoryFolderOfTheRoot:)."

	^ self isShared
		and: [ aLayout isMemoryFolderOfTheRoot: (aLayout fileAt: path) ]
]

{ #category : 'testing' }
GtLClaudeMemory >> isOff [
	^ place = #off
]

{ #category : 'testing' }
GtLClaudeMemory >> isShared [
	^ place = #folder
]

{ #category : 'printing' }
GtLClaudeMemory >> label [
	"How the Settings view names me: a shared folder by its path."

	^ self labelIn: nil
]

{ #category : 'printing' }
GtLClaudeMemory >> labelIn: aLayoutOrNil [
	"How the forms and the header name me: a memory folder of the root by its name, another by its path."

	self isClaudesDefault ifTrue: [ ^ 'Claude''s default (the agent folder''s)' ].
	self isOff ifTrue: [ ^ 'Off' ].
	^ 'Shared: '
		, (aLayoutOrNil ifNil: [ path ] ifNotNil: [ :aLayout | self textIn: aLayout ])
]

{ #category : 'converting' }
GtLClaudeMemory >> optionValue [
	"What fromOptionValue: reads back: the header's Memory option."

	^ self isShared ifTrue: [ path ] ifFalse: [ place asString ]
]

{ #category : 'accessing' }
GtLClaudeMemory >> path [
	"The absolute path of a shared memory folder; nil otherwise."

	^ path
]

{ #category : 'accessing' }
GtLClaudeMemory >> place [
	"#agentFolder (Claude's default), #folder (a shared memory folder, at path) or #off."

	^ place
]

{ #category : 'printing' }
GtLClaudeMemory >> printOn: aStream [
	aStream nextPutAll: 'Claude memory: '.
	self isShared
		ifTrue: [ aStream nextPutAll: (path ifNil: [ 'a folder without its path' ]) ]
		ifFalse: [ aStream nextPutAll: place asString ]
]

{ #category : 'initialization' }
GtLClaudeMemory >> setPlace: aSymbol path: aPathStringOrNil [
	place := aSymbol.
	path := aPathStringOrNil
]

{ #category : 'converting' }
GtLClaudeMemory >> settingsEntries [
	"The Claude Code settings a run passes for me, in --settings in a Terminal and in the settings of the Claude Code options through ACP: autoMemoryDirectory for a shared folder, autoMemoryEnabled false for off, none for Claude's default."

	| theEntries |
	theEntries := OrderedDictionary new.
	self isShared ifTrue: [ theEntries at: 'autoMemoryDirectory' put: path ].
	self isOff ifTrue: [ theEntries at: 'autoMemoryEnabled' put: false ].
	^ theEntries
]

{ #category : 'printing' }
GtLClaudeMemory >> textIn: aLayout [
	"What fromText:in: reads back: agentFolder, off, the name of a memory folder of the root, else the path."

	self isClaudesDefault ifTrue: [ ^ self class agentFolderText ].
	self isOff ifTrue: [ ^ self class offText ].
	(self isNamedIn: aLayout) ifTrue: [ ^ (aLayout fileAt: path) basename ].
	^ path
]
