"
I am the operating system the image runs on, seen as a set of services.

Code that starts processes, runs commands or changes files asks me for an intent (start a detached process, unpack an archive, replace a file) and never builds a native command itself, so the same code runs on every system and a plan can show what a step will do. My services render each intent for my system: {{gtMethod:GtLHost>>#processes}} ({{gtClass:GtLProcessService}}), {{gtMethod:GtLHost>>#files}} ({{gtClass:GtLFileService}}), {{gtMethod:GtLHost>>#shell}} ({{gtClass:GtLShellDialect}}), terminals, layout ({{gtClass:GtLInstallationLayout}}), account ({{gtClass:GtLAccountService}}), ports ({{gtClass:GtLPortProbe}}) and agents ({{gtClass:GtLAgentConventions}}). Simple file changes I make myself, on a file or on a location, a named root and a path ({{gtMethod:GtLHost>>#fileAt:}}, {{gtMethod:GtLHost>>#write:to:}}, {{gtMethod:GtLHost>>#rename:to:}}, {{gtMethod:GtLHost>>#deleteTree:}}).

The rules a caller relies on:
- One rule refuses what my system has not built ({{gtMethod:GtLHost>>#refusalFor:}}): each intent needs a capability, and without it the text names the intent, my system and the capability, such as ""Starting an image is not built for Windows yet: it needs process identity, detaching and tree termination"". A consumer adds its own intents and capabilities in class-side methods of mine marked `<gtlHostIntents>` and `<gtlHostCapabilities>`.
- Every change goes through one gate, {{gtMethod:GtLHost>>#change:do:}}: my read-only copy ({{gtMethod:GtLHost>>#asReadOnly}}, for planning, checks and previews) refuses it with {{gtClass:GtLSideEffectWhilePlanning}}, and an intent my system has not built is refused with {{gtClass:GtLHostRefusal}}.
- {{gtMethod:GtLHost>>#canonicalKeyOf:}} gives two spellings of one folder one key, its real path, case-folded where the file system is not case sensitive, also before the folder exists.

{{gtMethod:GtLHost class>>#current}} is the host of this VM, detected once per image start; a consumer may set another one ({{gtMethod:GtLHost class>>#current:}}). So I am a seam: a place where an example or a consumer puts a fake system, such as a host whose effects are faked in memory, in place of the real one. Each system is a subclass: {{gtClass:GtLMacHost}} and {{gtClass:GtLLinuxHost}} under {{gtClass:GtLPosixHost}}, {{gtClass:GtLWindowsHost}} and {{gtClass:GtLUnknownHost}} under {{gtClass:GtLUnbuiltHost}}. A system I do not know never falls back to POSIX ({{gtMethod:GtLHost class>>#forOSPlatform:}}).
"
Class {
	#name : 'GtLHost',
	#superclass : 'Object',
	#instVars : [
		'architecture',
		'readOnly',
		'services',
		'roots'
	],
	#classVars : [
		'Current',
		'Detected',
		'DetectedSession'
	],
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}

{ #category : 'instance creation' }
GtLHost class >> architecture: anArchitecture [
	"A host that says it runs on anArchitecture whatever the VM runs on: examples pin it, so that they name the same downloads on every machine."

	^ self new architecture: anArchitecture
]

{ #category : 'capabilities' }
GtLHost class >> capabilityLabels [
	"The capabilities a system may have built, with their labels: the generic ones, and those a client declares in a class-side method of mine with the pragma <gtlHostCapabilities> that answers a dictionary like genericCapabilityLabels."

	| theLabels |
	theLabels := self genericCapabilityLabels.
	(Pragma allNamed: #gtlHostCapabilities in: GtLHost class)
		do: [ :each | theLabels addAll: (GtLHost perform: each method selector) ].
	^ theLabels
]

{ #category : 'accessing' }
GtLHost class >> current [
	"The host of this VM: the one a client set (current:), else the one that runs on OSPlatform current, detected once per image start."

	Current ifNotNil: [ ^ Current ].
	(Detected notNil and: [ DetectedSession == Smalltalk session ])
		ifFalse: [ Detected := self forOSPlatform: OSPlatform current.
			DetectedSession := Smalltalk session ].
	^ Detected
]

{ #category : 'accessing' }
GtLHost class >> current: aHostOrNil [
	"A client's host for this image: the workbench image's environment and the startup run of an agent image take it; nil goes back to the host of the VM."

	Current := aHostOrNil
]

{ #category : 'accessing' }
GtLHost class >> forOSPlatform: anOSPlatform [
	^ (self
		hostClassAmong: self allSubclasses
		such: [ :each | each runsOn: anOSPlatform ]
		ifNone: [ ^ GtLUnknownHost named: anOSPlatform name asString ]) new
]

{ #category : 'capabilities' }
GtLHost class >> genericCapabilityLabels [
	^ Dictionary new
		at: #imageProcesses put: 'process identity, detaching and tree termination';
		at: #atomicFiles put: 'replacing a file atomically';
		at: #releaseImages put: 'the release layout and the installer asset';
		at: #copyWithLinks put: 'junctions or hard links';
		at: #ports put: 'reliable port checks';
		at: #commands put: 'a shell and its commands';
		yourself
]

{ #category : 'capabilities' }
GtLHost class >> genericIntents [
	"The intents of the generic actions and services, with their labels and the capabilities they need (intents)."

	^ Dictionary new
		at: #startImage put: 'Starting an image' -> #imageProcesses;
		at: #stopImage put: 'Stopping an image' -> #imageProcesses;
		at: #killImage put: 'Killing an image' -> #imageProcesses;
		at: #spawnDetached put: 'Starting a detached process' -> #imageProcesses;
		at: #identifyProcess
			put: 'Telling a process by its pid and start time' -> #imageProcesses;
		at: #terminateTree put: 'Stopping a process tree' -> #imageProcesses;
		at: #replaceFile put: 'Replacing a file' -> #atomicFiles;
		at: #downloadFile put: 'Downloading a file' -> #commands;
		at: #downloadRelease put: 'Downloading a GT release' -> #releaseImages;
		at: #unpackArchive put: 'Unpacking an archive' -> #commands;
		at: #cloneTree put: 'Copying a folder tree' -> #commands;
		at: #linkFile put: 'Linking a file' -> #copyWithLinks;
		at: #probePorts put: 'Checking ports' -> #ports;
		at: #runCommand put: 'Running a command' -> #commands;
		at: #writeScripts put: 'Writing scripts and hook commands' -> #commands;
		yourself
]

{ #category : 'instance creation' }
GtLHost class >> hostClassAmong: theClasses such: aBlock ifNone: anAbsentBlock [
	"The concrete host class for which aBlock holds that is the closest to me, then the first by name: the workbench's own host of a system, never a client's subclass of it (a client sets its host with current: or the environment's host:)."

	| theCandidates |
	theCandidates := theClasses select: [ :each | each isAbstract not and: [ aBlock value: each ] ].
	theCandidates ifEmpty: [ ^ anAbsentBlock value ].
	^ (theCandidates
		asSortedCollection: [ :a :b | 
			a allSuperclasses size < b allSuperclasses size
				or: [ a allSuperclasses size = b allSuperclasses size and: [ a name <= b name ] ] ]) first
]

{ #category : 'capabilities' }
GtLHost class >> intents [
	"Every intent a planner or a service may ask, with its label and the capability it needs: the generic ones, and those a client declares in a class-side method of mine with the pragma <gtlHostIntents> that answers a dictionary like genericIntents."

	| theIntents |
	theIntents := self genericIntents.
	(Pragma allNamed: #gtlHostIntents in: GtLHost class)
		do: [ :each | theIntents addAll: (GtLHost perform: each method selector) ].
	^ theIntents
]

{ #category : 'testing' }
GtLHost class >> isAbstract [
	^ self == GtLHost or: [ self == GtLPosixHost or: [ self == GtLUnbuiltHost ] ]
]

{ #category : 'instance creation' }
GtLHost class >> linux [
	^ GtLLinuxHost new
]

{ #category : 'accessing' }
GtLHost class >> loopbackUrlOfPort: aPort [
	"The URL of an HTTP server of this machine on aPort, by the address the servers listen on (127.0.0.1, GtLGuardedHttpServer), never localhost, which a client may resolve to ::1 first."

	^ 'http://127.0.0.1:' , aPort printString , '/'
]

{ #category : 'instance creation' }
GtLHost class >> macOS [
	^ GtLMacHost new
]

{ #category : 'instance creation' }
GtLHost class >> named: aSystemName architecture: anArchitecture [
	"The host of the system that calls itself aSystemName (MacOS, Linux, Windows) with anArchitecture, whatever the VM runs on; an unknown name gets a host without capabilities."

	^ (self
		hostClassAmong: self allSubclasses
		such: [ :each | each systemName = aSystemName ]
		ifNone: [ ^ (GtLUnknownHost named: aSystemName) architecture: anArchitecture ])
		architecture: anArchitecture
]

{ #category : 'testing' }
GtLHost class >> runsOn: anOSPlatform [
	^ false
]

{ #category : 'accessing' }
GtLHost class >> systemName [
	"The name of the system my instances are, for the systems I know; nil for the others."

	^ nil
]

{ #category : 'instance creation' }
GtLHost class >> windows [
	^ GtLWindowsHost new
]

{ #category : 'services' }
GtLHost >> account [
	^ self service: #account ifAbsent: [ self newAccount ]
]

{ #category : 'accessing' }
GtLHost >> agents [
	^ self service: #agents ifAbsent: [ GtLAgentConventions new ]
]

{ #category : 'accessing' }
GtLHost >> architecture [
	"aarch64 or x86_64, as the VM names the processor, unless pinned (architecture:)."

	^ architecture
		ifNil: [ (#('aarch64' 'arm64') includes: (Smalltalk vm getSystemAttribute: 1003))
				ifTrue: [ 'aarch64' ]
				ifFalse: [ 'x86_64' ] ]
]

{ #category : 'accessing' }
GtLHost >> architecture: aString [
	architecture := aString
]

{ #category : 'read only' }
GtLHost >> asReadOnly [
	"A copy with services of its own (they hold it as their host) that reads as I read and refuses every change with GtLSideEffectWhilePlanning."

	^ self copy beReadOnly
]

{ #category : 'read only' }
GtLHost >> beReadOnly [
	readOnly := true
]

{ #category : 'locations' }
GtLHost >> bytesIn: aLocation [
	"The bytes of the files of a file or of a folder tree, through my files service (GtLFileService>>#bytesIn:); a link counts nothing and is never followed, a missing file counts nothing."

	^ self files bytesIn: (self fileAt: aLocation)
]

{ #category : 'resources' }
GtLHost >> canonicalKeyOf: aFileOrLocation [
	"A resource key that two spellings of one folder share: the real path, case-folded where the file system is not case sensitive (gt-1 and GT-1 on macOS are one key; /tmp and /private/tmp too). A folder that does not exist yet has the key it will have: the real path of its longest existing parent, then the rest of its path; a link whose target does not exist yet is followed to that target (up to 32 links)."

	| anExisting theRest aName theLinksLeft |
	anExisting := (self fileAt: aFileOrLocation) asAbsolute.
	theRest := OrderedCollection new.
	theLinksLeft := 32.
	[ anExisting exists or: [ anExisting isRoot ] ]
		whileFalse: [ (anExisting isSymlink and: [ theLinksLeft > 0 ])
				ifTrue: [ theLinksLeft := theLinksLeft - 1.
					anExisting := (self files linkTargetOf: anExisting) asAbsolute ]
				ifFalse: [ theRest addFirst: anExisting basename.
					anExisting := anExisting parent ] ].
	aName := (theRest
			inject: (self files realPathOf: anExisting)
			into: [ :aParent :each | aParent / each ]) fullName.
	^ self isCaseSensitive ifTrue: [ aName ] ifFalse: [ aName asLowercase ]
]

{ #category : 'capabilities' }
GtLHost >> capabilities [
	"What my system has built: the capabilities of GtLHost class>>capabilityLabels."

	^ self subclassResponsibility
]

{ #category : 'changing' }
GtLHost >> change: anIntent do: aBlock [
	"The one gate of every change: refused on a read-only copy and when my system cannot do anIntent."

	self isReadOnly
		ifTrue: [ ^ GtLSideEffectWhilePlanning signal: anIntent , ' asked of a read-only host' ].
	self refuseUnless: anIntent.
	^ aBlock value
]

{ #category : 'locations' }
GtLHost >> childNamesOf: aLocation [
	| aFile |
	aFile := self fileAt: aLocation.
	^ aFile exists
		ifTrue: [ (aFile children collect: [ :each | each basename ]) asSortedCollection asArray ]
		ifFalse: [ #() ]
]

{ #category : 'locations' }
GtLHost >> contentsOf: aLocation [
	"The text of a file, or nil when it is missing."

	| aFile |
	aFile := self fileAt: aLocation.
	aFile exists ifFalse: [ ^ nil ].
	^ aFile contents
]

{ #category : 'locations' }
GtLHost >> copyFile: aLocation to: anotherLocation [
	"Copies one file to a path where nothing is yet; the folder is made first."

	^ self
		change: #copyFile
		do: [ | aFile |
			aFile := self fileAt: anotherLocation.
			aFile parent ensureCreateDirectory.
			(self fileAt: aLocation) copyTo: aFile.
			aFile ]
]

{ #category : 'processes' }
GtLHost >> currentProcessIdentity [
	"This image's own process, as a dictionary of pid and start time (GtLProcessIdentity>>asDictionary), as the operation core records it; the processes service answers the identity itself (ownIdentity)."

	^ self processes ownIdentity asDictionary
]

{ #category : 'locations' }
GtLHost >> deleteTree: aLocation [
	"Deletes a file, or a folder with everything in it, never following a link: a link is removed as a link (GtLSafeDeletion). Answers the deletion, which counts what it removed."

	^ self
		change: #deleteTree
		do: [ GtLSafeDeletion new
				deleteTree: (self fileAt: aLocation);
				yourself ]
]

{ #category : 'locations' }
GtLHost >> ensureFolder: aLocation [
	^ self change: #ensureFolder do: [ (self fileAt: aLocation) ensureCreateDirectory ]
]

{ #category : 'locations' }
GtLHost >> exists: aLocation [
	^ (self fileAt: aLocation) exists
]

{ #category : 'locations' }
GtLHost >> fileAt: aFileOrLocation [
	"A file reference as it is, or a location (root and path) through my named roots (resolve:in:)."

	(aFileOrLocation respondsTo: #root) ifFalse: [ ^ aFileOrLocation ].
	^ self
		resolve: aFileOrLocation
		in: (self roots
				at: aFileOrLocation root
				ifAbsent: [ self error: 'no root named ' , aFileOrLocation root asString ])
]

{ #category : 'services' }
GtLHost >> files [
	^ self service: #files ifAbsent: [ self newFiles ]
]

{ #category : 'locations' }
GtLHost >> freeBytesAt: aFileOrLocation [
	"The free bytes of the volume of the folder, or of its nearest existing parent (GtLFileService>>#freeBytesAt:)."

	^ self files freeBytesAt: (self fileAt: aFileOrLocation)
]

{ #category : 'processes' }
GtLHost >> freezeTreesOf: theProcesses [
	"STOP for each of theProcesses and its tree, in rounds until a round finds no new member (GtLProcessService>>#frozenTreeOf:, the one such loop): a stopped process starts no child, so the answer is every live process of the trees, none of which can run on, theProcesses first. The members are confirmed identities (pid and start time), so a pid the OS gave to another process is never taken for one."

	^ ((self processes frozenTreeOf: (theProcesses collect: [ :each | each asProcessIdentity ]))
		collect: [ :each | self processWithPid: each pid startTime: each startTime ])
		reject: [ :each | each isNil ]

]

{ #category : 'views' }
GtLHost >> gtCapabilitiesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Capabilities';
		question: 'Which capabilities has this system built, and what does each one let a caller do?';
		priority: 25;
		items: [ | theBuilt |
			theBuilt := self capabilities.
			(GtLHost capabilityLabels associations
				asSortedCollection: [ :a :b | a key < b key ])
				collect: [ :each | 
					{each key.
						each value.
						theBuilt includes: each key} ] ];
		column: 'Capability'
			text: [ :each | each first ]
			width: 140;
		column: 'Built'
			text: [ :each | 
				(each at: 3)
					ifTrue: [ 'yes' ]
					ifFalse: [ 'no' asRopedText foreground: Color red ] ]
			width: 50;
		column: 'What it is' text: [ :each | each second ]
]

{ #category : 'views' }
GtLHost >> gtSummaryFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Summary';
		question: 'Which system is this host, may it change anything, and which folders do its named roots stand for?';
		priority: 20;
		items: [ {'System' -> self systemName.
				'Architecture' -> self architecture.
				'Read only' -> (self isReadOnly ifTrue: [ 'yes' ] ifFalse: [ 'no' ])}
				, ((self roots associations asSortedCollection: [ :a :b | a key < b key ])
						collect: [ :each | ('Root ' , each key) -> each value ]) asArray ];
		column: 'Property'
			text: [ :each | each key ]
			width: 140;
		column: 'Value'
			text: [ :each | each value isString ifTrue: [ each value ] ifFalse: [ each value printString ] ];
		send: [ :each | each value ]
]

{ #category : 'capabilities' }
GtLHost >> hasCapability: aSymbol [
	^ self capabilities includes: aSymbol
]

{ #category : 'testing' }
GtLHost >> hasProgram: aPath [
	"Whether my system has the program at aPath, so a service picks its fallback where a distribution does not install it."

	^ (FileSystem disk referenceTo: aPath) exists
]

{ #category : 'testing' }
GtLHost >> isAlive: aProcess [
	^ self processes isAlive: aProcess asProcessIdentity
]

{ #category : 'testing' }
GtLHost >> isCaseSensitive [
	^ self subclassResponsibility
]

{ #category : 'locations' }
GtLHost >> isFolder: aLocation [
	"Whether a folder is there, not a link to one: isDirectory follows a link."

	| aFile |
	aFile := self fileAt: aLocation.
	^ aFile isSymlink not and: [ aFile isDirectory ]
]

{ #category : 'testing' }
GtLHost >> isReadOnly [
	^ readOnly = true
]

{ #category : 'processes' }
GtLHost >> kill: aProcess [
	^ self processes signal: 'KILL' identity: aProcess asProcessIdentity
]

{ #category : 'services' }
GtLHost >> layout [
	^ self service: #layout ifAbsent: [ self newLayout ]
]

{ #category : 'paths' }
GtLHost >> nativePathOf: aFile [
	"The path as my system writes it into a script, a command or an agent file."

	^ self files nativePathOf: aFile
]

{ #category : 'services' }
GtLHost >> newAccount [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newFiles [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newLayout [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newProcesses [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newShell [
	^ self subclassResponsibility
]

{ #category : 'services' }
GtLHost >> newTerminals [
	^ GtLTerminalService new
]

{ #category : 'locations' }
GtLHost >> overwriteJson: aDictionary in: aLocation [
	"Not atomic: writes over the file in place, padded with spaces to the size it had, so a volume too full for a temporary file still takes it; a missing file is made. A text longer than the file grows it, which a full volume takes only within the file's last block. Only for a small record written where a stop half way is told by its readers (GtLFolderMarker>>#deleteFolder:on:)."

	^ self
		change: #replaceFile
		do: [ | aFile aString |
			aFile := self fileAt: aLocation.
			aString := GtLAtomicFile jsonStringOf: aDictionary.
			aString := aString
					, (String
							new: ((aFile exists ifTrue: [ aFile size ] ifFalse: [ 0 ]) - aString utf8Encoded size
									max: 0)
							withAll: $ ).
			aFile
				binaryWriteStreamDo: [ :aStream | aStream nextPutAll: aString utf8Encoded ].
			aFile ]
]

{ #category : 'services' }
GtLHost >> ports [
	^ self service: #ports ifAbsent: [ GtLPortProbe new ]
]

{ #category : 'copying' }
GtLHost >> postCopy [
	super postCopy.
	services := nil
]

{ #category : 'printing' }
GtLHost >> printOn: aStream [
	aStream
		nextPutAll: self systemName;
		nextPutAll: ' host'.
	self isReadOnly ifTrue: [ aStream nextPutAll: ' (read only)' ]
]

{ #category : 'processes' }
GtLHost >> processGroupLeftBy: aProcess [
	"The live members of the process group aProcess leads, but aProcess, from one listing (GtLProcessService>>#groupMembersOf:): a member outlives its root when the root alone was killed, as the cp or curl of a long command whose wrapper died. Each member is a confirmed identity (pid and start time). Only for the step that started aProcess and saw it alive at its last look (GtLOperationStep>>#stopTheGroupLeftBy:): while a member of its group lives, that group id is not given to another process. A stored identity (a GtLProcessIdentity read back from a record) is refused: once its process is gone, a group of that id may be another program's."

	(aProcess isKindOf: GtLProcessIdentity)
		ifTrue: [ ^ self
				error: 'the process group of a stored identity is never listed: '
						, aProcess printString ].
	^ ((self processes groupMembersOf: aProcess asProcessIdentity)
		collect: [ :each | self processWithPid: each pid startTime: each startTime ])
		reject: [ :each | each isNil ]
]

{ #category : 'processes' }
GtLHost >> processTreeOf: aProcess [
	"The live processes of aProcess's tree, root first, from one listing: taken before any signal, since once the root is gone its children are no longer found below it. Each member is a confirmed identity (pid and start time)."

	^ ((self processes treeOf: aProcess asProcessIdentity)
		collect: [ :each | self processWithPid: each pid startTime: each startTime ])
		reject: [ :each | each isNil ]
]

{ #category : 'processes' }
GtLHost >> processWithPid: anInteger [
	"The process that has the pid now, with its start time: after a restart it may be another process than the one that had it."

	^ self processes hostProcessWithPid: anInteger on: self
]

{ #category : 'processes' }
GtLHost >> processWithPid: anInteger startTime: aString [
	"Only a confirmed identity: the pid and the start time the process had when it was owned."

	^ (self processWithPid: anInteger)
		ifNotNil: [ :aProcess | aProcess startTime = aString ifTrue: [ aProcess ] ifFalse: [ nil ] ]
]

{ #category : 'services' }
GtLHost >> processes [
	^ self service: #processes ifAbsent: [ self newProcesses ]
]

{ #category : 'locations' }
GtLHost >> readJson: aLocation [
	| aFile |
	aFile := self fileAt: aLocation.
	aFile exists ifFalse: [ ^ nil ].
	^ STONJSON fromString: aFile contents
]

{ #category : 'capabilities' }
GtLHost >> refusalFor: anIntent [
	"nil when I can do anIntent, else the one text of every refusal: <intent label> is not built for <system name> yet: it needs <capability label>. An intent that needs no capability is never refused."

	| anEntry |
	anEntry := self class intents at: anIntent ifAbsent: [ ^ nil ].
	(self hasCapability: anEntry value) ifTrue: [ ^ nil ].
	^ anEntry key , ' is not built for ' , self systemName , ' yet: it needs '
		, (self class capabilityLabels at: anEntry value)
]

{ #category : 'capabilities' }
GtLHost >> refuseUnless: anIntent [
	(self refusalFor: anIntent) ifNotNil: [ :aText | GtLHostRefusal signal: aText ]
]

{ #category : 'locations' }
GtLHost >> rename: aLocation to: anotherLocation [
	"Gives a file or a folder another path on the same volume, in one rename(2): signals FileExists when something is at that path already, and never moves into it or copies."

	^ self
		change: #rename
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile fileSystem rename: aFile to: (self fileAt: anotherLocation) ]
]

{ #category : 'locations' }
GtLHost >> resolve: aLocation in: aFolder [
	"The one resolution of a location (a root and a path) under the folder of its root: an empty path is the folder itself."

	^ aLocation path isEmpty
		ifTrue: [ aFolder ]
		ifFalse: [ aFolder resolveString: aLocation path ]
]

{ #category : 'locations' }
GtLHost >> root: aName is: aFileReference [
	"Locations name a root and a path; I resolve the root."

	self roots at: aName put: aFileReference
]

{ #category : 'locations' }
GtLHost >> roots [
	^ roots ifNil: [ roots := Dictionary new ]
]

{ #category : 'processes' }
GtLHost >> run: aCommand [
	"A short command, answering its result (GtLProcessResult)."

	^ self processes runShort: aCommand
]

{ #category : 'services' }
GtLHost >> service: aName ifAbsent: aBlock [
	services ifNil: [ services := Dictionary new ].
	^ services
		at: aName
		ifAbsentPut: [ aBlock value
				host: self;
				yourself ]
]

{ #category : 'locations' }
GtLHost >> sha256Of: aLocation [
	| aFile |
	aFile := self fileAt: aLocation.
	aFile exists ifFalse: [ ^ nil ].
	^ self files sha256Of: aFile
]

{ #category : 'services' }
GtLHost >> shell [
	"The language of the scripts, environment files and hook commands written for agents (GtLShellDialect)."

	^ self service: #shell ifAbsent: [ self newShell ]
]

{ #category : 'processes' }
GtLHost >> signal: aSignalName treeOf: aProcess [
	"Fire and forget: the signal goes to the whole tree now, and nothing waits for it to end."

	^ self processes signal: aSignalName treeOf: aProcess asProcessIdentity
]

{ #category : 'processes' }
GtLHost >> spawn: aCommand [
	"A detached process (GtLHostProcess)."

	^ GtLHostProcess
		identity: (self processes spawnDetached: aCommand)
		name: aCommand commandString
		host: self
]

{ #category : 'processes' }
GtLHost >> startLong: aCommand exitCodeFile: aLocation [
	"A detached command (GtLHostProcess) that writes its exit code into the file at aLocation when it ends; the file's folder is made first."

	^ self
		change: #spawnDetached
		do: [ (self fileAt: aLocation) parent ensureCreateDirectory.
			GtLHostProcess
				identity: (self processes
						startLong: aCommand
						exitCodeFile: (self fileAt: aLocation))
				name: aCommand commandString
				host: self ]
]

{ #category : 'accessing' }
GtLHost >> systemName [
	^ self class systemName ifNil: [ self subclassResponsibility ]
]

{ #category : 'services' }
GtLHost >> terminals [
	^ self service: #terminals ifAbsent: [ self newTerminals ]
]

{ #category : 'locations' }
GtLHost >> write: aString to: aLocation [
	"Atomic: GtLAtomicFile writes a temporary file and renames it over the target; the folder is made first."

	^ self
		change: #replaceFile
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile parent ensureCreateDirectory.
			(GtLAtomicFile on: aFile) write: aString.
			aFile ]
]

{ #category : 'locations' }
GtLHost >> writeJson: aDictionary to: aLocation [
	"Atomic: GtLAtomicFile writes a temporary file and renames it over the target."

	^ self
		change: #replaceFile
		do: [ | aFile |
			aFile := self fileAt: aLocation.
			aFile parent ensureCreateDirectory.
			(GtLAtomicFile on: aFile) writeJson: aDictionary ]
]
