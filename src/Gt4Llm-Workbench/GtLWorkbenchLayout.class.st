"
I name the folders and files of a workbench under its root, so that the structure of the root is defined in one place.

Under the root: `sessions/` (one folder per work session, with its `session.json`), `creating/`, `agents/`, `agents-shared/` (the shared agent folders, {{gtMethod:GtLWorkbenchLayout>>#sharedAgentsDirectory}}), `downloads/`, `exports/`, `registry/`, `memories/` (the shared memory folders of Claude Code, {{gtMethod:GtLWorkbenchLayout>>#memoriesDirectory}}), `measurements/`, `logs/` and `trash/`, and the files `settings.json`, `lease.lock`, `categories.json` and `journal.jsonl`. The workbench agent's folder is outside the root ({{gtMethod:GtLWorkbenchLayout>>#workbenchAgentFolder}}).

{{gtMethod:GtLWorkbenchLayout class>>#current}} is the layout of the code: the class-side method with the highest `<gtLWorkbenchLayout: n>`, whose default root is `~/gt/workbench`; a client package adds one with a higher n. The image's workbench may still be on another root ({{gtClass:GtLWorkbenchRootChoice}}), with the same names ({{gtMethod:GtLWorkbenchLayout>>#withRoot:}}). Paths kept in records resolve on the file system of my root ({{gtMethod:GtLWorkbenchLayout>>#fileAt:}}), so a workbench on a memory file system never touches the disk.
"
Class {
	#name : 'GtLWorkbenchLayout',
	#superclass : 'Object',
	#instVars : [
		'root',
		'workbenchAgentFolder',
		'sessionsFolderName'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchLayout class >> current [
	"The layout of the workbench the image starts: the class-side method with the highest <gtLWorkbenchLayout: n>. A client package adds one with a higher number to keep its sessions elsewhere."

	^ self
		perform: ((Pragma allNamed: #gtLWorkbenchLayout: in: self class)
				detectMax: [ :each | each argumentAt: 1 ]) methodSelector
]

{ #category : 'instance creation' }
GtLWorkbenchLayout class >> default [
	<gtLWorkbenchLayout: 0>
	^ self root: FileLocator home asFileReference / 'gt' / 'workbench'
]

{ #category : 'instance creation' }
GtLWorkbenchLayout class >> root: aDirectory [
	^ self new root: aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> agentsDirectory [
	^ root / 'agents'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> categoriesFile [
	^ self root / 'categories.json'
]

{ #category : 'creating' }
GtLWorkbenchLayout >> createExclusively: aDirectory [
	"Answers false when the directory exists. The store decides how (mkdir(2) on disk), never a branch on the kind of file system."

	aDirectory parent ensureCreateDirectory.
	^ aDirectory fileSystem store gtlCreateDirectoryExclusively: aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> creatingDirectory [
	"A Create makes the folder of its work session here, under the session's name, and renames it into the sessions folder once its session.json is written: no session folder is ever seen without its descriptor."

	^ root / 'creating'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> descriptorFileIn: aSessionDirectory [
	^ aSessionDirectory / GtLWorkSessionDescriptor fileName
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> downloadsDirectory [
	^ root / 'downloads'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> exportsDirectory [
	^ root / 'exports'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> fileAt: aPathString [
	"Persisted paths are strings: they resolve on the file system of the root, so a memory workbench never touches the disk."

	^ root fileSystem referenceTo: aPathString
]

{ #category : 'testing' }
GtLWorkbenchLayout >> folderLike: aFileReference for: aNameForm [
	"An existing folder beside aFileReference whose name has the same form for aNameForm (GtLAgentKind>>folderNameFormOf:, a request delegates to its agent kind): the same folder on a case-insensitive volume, or one that gives Claude the same project folder; nil when there is none."

	| aForm |
	aFileReference parent exists ifFalse: [ ^ nil ].
	aForm := aNameForm folderNameFormOf: aFileReference basename.
	^ aFileReference parent children
		detect: [ :each | (aNameForm folderNameFormOf: each basename) = aForm ]
		ifNone: [ nil ]
]

{ #category : 'views' }
GtLWorkbenchLayout >> gtFoldersFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Folders';
		priority: 5;
		question: 'Which folders and files under this workbench root make it up, and which of them exist yet?';
		items: [ {'root' -> root.
				'work sessions' -> self sessionsDirectory.
				'being created' -> self creatingDirectory.
				'trash' -> self trashDirectory.
				'logs' -> self logsDirectory.
				'registry (hook records)' -> self registryDirectory.
				'downloads' -> self downloadsDirectory.
				'exports (agent image code)' -> self exportsDirectory.
				'agent folders' -> self agentsDirectory.
				'shared agent folders' -> self sharedAgentsDirectory.
				'memory folders' -> self memoriesDirectory.
				'measurements' -> self measurementsDirectory.
				'settings' -> self settingsFile.
				'workbench journal' -> self journalFile.
				'lease' -> self leaseFile.
				'categories' -> self categoriesFile} ];
		column: 'Part'
			text: [ :each | each key ]
			width: 180;
		column: 'Path' text: [ :each | each value fullName ];
		column: 'Exists'
			text: [ :each | each value exists ifTrue: [ 'yes' ] ifFalse: [ 'no' ] ]
			width: 60;
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLWorkbenchLayout >> hasDefaultWorkbenchAgentFolder [
	^ workbenchAgentFolder isNil
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> isInSharedAgentsDirectory: aDirectory [
	"Whether aDirectory is <root>/agents-shared or lies in it, also named through a link: such a folder outlives its work sessions, whichever agent folder choice reached it."

	| theShared aReal |
	theShared := self realFileOf: self sharedAgentsDirectory.
	aReal := self realFileOf: aDirectory.
	^ aReal = theShared or: [ theShared contains: aReal ]
]

{ #category : 'testing' }
GtLWorkbenchLayout >> isLink: aFileReference [
	^ aFileReference isSymlink
]

{ #category : 'memories' }
GtLWorkbenchLayout >> isMemoryFolderOfTheRoot: aFile [
	"Whether aFile is one of the root's memory folders, <root>/memories/<name>, also through a link: a work session names it by its name."

	^ (self realFileOf: aFile) parent = (self realFileOf: self memoriesDirectory)
]

{ #category : 'testing' }
GtLWorkbenchLayout >> isSessionDirectory: aDirectory [
	^ aDirectory parent = self sessionsDirectory
		and: [ (self isLink: aDirectory) not
				and: [ aDirectory isDirectory and: [ (self descriptorFileIn: aDirectory) exists ] ] ]
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> journalFile [
	^ self root / 'journal.jsonl'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> leaseFile [
	^ root / 'lease.lock'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> logsDirectory [
	"The workbench image's Beacon log files; nothing of the workbench deletes them."

	^ root / 'logs'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> measurementsDirectory [
	^ root / 'measurements'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> memoriesDirectory [
	"The shared memory folders named by their name (GtLClaudeMemory class>>#fromText:in:), <name> each, made at the first launch that uses one and never deleted by the workbench."

	^ root / 'memories'
]

{ #category : 'printing' }
GtLWorkbenchLayout >> printOn: aStream [
	aStream
		nextPutAll: 'Layout at ';
		nextPutAll: root fullName
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> realFileOf: aFile [
	"aFile without . and .. (canonicalize) and with every link of its path resolved (realpath), also when it does not exist yet: the nearest folder above it that exists is resolved, and the rest of the path kept. The climb goes up from a path without .., so it ends at the root at the latest; a .. left at the top stops it too. A memory file system has no links."

	| anExisting theRest |
	anExisting := aFile canonicalize.
	theRest := OrderedCollection new.
	[ anExisting exists
		or: [ anExisting isRoot or: [ anExisting basename = '..' ] ] ]
		whileFalse: [ theRest addFirst: anExisting basename.
			anExisting := anExisting parent ].
	^ theRest
		inject: (anExisting fileSystem
				referenceTo: (anExisting fileSystem store gtlRealPathOf: anExisting path))
		into: [ :aParent :each | aParent / each ]
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> realPathOf: aPathString [
	"The path of the file aPathString names, with . and .. taken away and every link resolved (realFileOf:): the path the host, Claude Code and Codex name it by, so that one folder has one path."

	^ (self realFileOf: (self fileAt: aPathString) canonicalize) fullName
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> registryDirectory [
	^ root / 'registry'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> root [
	^ root
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> root: aDirectory [
	root := aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> sessionsDirectory [
	^ root / self sessionsFolderName
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> sessionsFolderName [
	^ sessionsFolderName ifNil: [ 'sessions' ]
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> sessionsFolderName: aString [
	sessionsFolderName := aString
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> settingsFile [
	^ root / 'settings.json'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> sharedAgentsDirectory [
	"The shared agent folders named by their name (GtLSharedAgentFolderPolicy), <name> each, made at the first start of a work session on one and never deleted by the workbench."

	^ root / 'agents-shared'
]

{ #category : 'printing' }
GtLWorkbenchLayout >> textOf: aFile [
	"A file under my root as its path relative to the root, such as agents-shared/default; another as its full path."

	^ (root contains: aFile)
		ifTrue: [ (aFile relativeTo: root) pathString ]
		ifFalse: [ aFile fullName ]
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> trashDirectory [
	"Delete renames a session folder here first: the row leaves the scan at once and stray writers cannot resurrect it."

	^ root / 'trash'
]

{ #category : 'copying' }
GtLWorkbenchLayout >> withRoot: aDirectory [
	"The same names on another root. Its workbench agent folder is beside that root (Claude-workbench-<root name>), since the workbench agent's .mcp.json names one workbench image's port: two workbench images on two roots never share it. The same root answers myself."

	aDirectory = root ifTrue: [ ^ self ].
	^ self copy
		root: aDirectory;
		workbenchAgentFolder: aDirectory parent / ('Claude-workbench-' , aDirectory basename);
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> workbenchAgentFolder [
	"Outside the root. By default under the home, for the root of the code's layout; a layout moved to another root has its own beside that root (withRoot:)."

	^ workbenchAgentFolder
		ifNil: [ FileLocator home asFileReference / 'gt' / 'Claude-workbench' ]
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> workbenchAgentFolder: aDirectory [
	workbenchAgentFolder := aDirectory
]
