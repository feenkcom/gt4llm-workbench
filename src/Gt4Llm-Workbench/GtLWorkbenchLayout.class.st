"
I know where a workbench keeps its files, so that the folder structure is defined in one place: sessions/, agents/, downloads/, exports/, registry/, measurements/, backups/ and trash/ under the root, its files (settings.json, manager.lock, categories.json, checkpoints.json, journal.jsonl), and the manager's own agent folder outside the root. A client may give another default root with a class-side method marked <gtLWorkbenchLayout: n> of a higher n; the image's workbench may be on another root still (GtLWorkbenchRootChoice), with my other names (withRoot:).
"
Class {
	#name : 'GtLWorkbenchLayout',
	#superclass : 'Object',
	#instVars : [
		'root',
		'managerAgentFolder',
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
GtLWorkbenchLayout >> backupsDirectory [
	"Where the workbench keeps copies of its own files before it changes their format (backups/format-migration-<stamp>)."

	^ root / 'backups'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> categoriesFile [
	^ self root / 'categories.json'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> checkpointsFile [
	^ self root / 'checkpoints.json'
]

{ #category : 'creating' }
GtLWorkbenchLayout >> createExclusively: aDirectory [
	"Answers false when the directory exists. The store decides how (mkdir(2) on disk), never a branch on the kind of file system."

	aDirectory parent ensureCreateDirectory.
	^ aDirectory fileSystem store gtlCreateDirectoryExclusively: aDirectory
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

{ #category : 'testing' }
GtLWorkbenchLayout >> hasDefaultManagerAgentFolder [
	^ managerAgentFolder isNil
]

{ #category : 'testing' }
GtLWorkbenchLayout >> isLink: aFileReference [
	^ aFileReference isSymlink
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
	^ root / 'manager.lock'
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> managerAgentFolder [
	"Outside the root. By default under the home, for the root of the code's layout; a layout moved to another root has its own beside that root (withRoot:)."

	^ managerAgentFolder
		ifNil: [ FileLocator home asFileReference / 'gt' / 'Claude-manager' ]
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> managerAgentFolder: aDirectory [
	managerAgentFolder := aDirectory
]

{ #category : 'accessing' }
GtLWorkbenchLayout >> measurementsDirectory [
	^ root / 'measurements'
]

{ #category : 'printing' }
GtLWorkbenchLayout >> printOn: aStream [
	aStream
		nextPutAll: 'Layout at ';
		nextPutAll: root fullName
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
GtLWorkbenchLayout >> trashDirectory [
	"Delete renames a session folder here first: the row leaves the scan at once and stray writers cannot resurrect it."

	^ root / 'trash'
]

{ #category : 'copying' }
GtLWorkbenchLayout >> withRoot: aDirectory [
	"The same names on another root. Its manager agent folder is beside that root (Claude-manager-<root name>), since the manager agent's .mcp.json names one manager's port: two managers on two roots never share it. The same root answers myself."

	aDirectory = root ifTrue: [ ^ self ].
	^ self copy
		root: aDirectory;
		managerAgentFolder: aDirectory parent / ('Claude-manager-' , aDirectory basename);
		yourself
]
