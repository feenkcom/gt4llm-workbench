"
I test how the workbench's JSON files and records stay readable across versions: typed records, format versions and keys this workbench does not know.

My inputs are literal files and records, of this format or of an older or newer one, read on memory file systems. The examples cover:
- every typed record class ({{gtClass:GtLTypedRecord}}) declares a type of its own in its role, and the registry ({{gtClass:GtLRecordTypes}}) names every declaration that would make a record ambiguous
- a renamed type reads through its alias, and a client's older record is migrated by its class
- a record of an unknown type, of a newer type version or with a type version that is no integer stays unresolved, is a problem of the spec and is written back as it is
- a client subclass without a type of its own is never written as its superclass's type
- every versioned file declares its format ({{gtClass:GtLFileFormat}}), and a fresh root holds every file in the current version ({{gtMethod:GtLWorkbenchJsonFormatExamples>>#everyVersionedFileDeclaresItsFormat}})
- older settings files are migrated, and a newer settings or categories file is read and never written over
- unknown keys survive a read and a write in every record of `session.json`, in `categories.json` and in `settings.json` ({{gtMethod:GtLWorkbenchJsonFormatExamples>>#unknownKeysSurviveARoundTripInEveryRecord}})
- a `settings.json` that cannot be read is a problem that says what is wrong with it, and the workbench runs on the defaults without writing over it ({{gtMethod:GtLWorkbenchJsonFormatExamples>>#anUnreadableSettingsFileSaysWhatIsWrongWithIt}})
- an agent folder manifest of a newer format is a problem of the request, and a step record with a value of the wrong kind is kept with its reason
- an image whose code reads an older `session.json` format refuses a service added to the file, saying to restart the image first

{{gtExample:GtLWorkbenchJsonFormatExamples>>#everyTypedRecordHasAUniqueTypeInItsRole|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLWorkbenchJsonFormatExamples>>#unknownTypeIsKeptVerbatimWithItsRole|codeExpanded=false|previewExpanded=true|previewHeight=150}}
"
Class {
	#name : 'GtLWorkbenchJsonFormatExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> aClientSubclassWithoutATypeOfItsOwnKeepsItsClass [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a client subclass of a workbench strategy that declares no type of its own is never written as its superclass''s type: its record names its class and reads back as that class while it is loaded; the spec and the registry name the missing type as a problem, and the work session still runs'>
	| aRecord |
	self
		withClassNamed: #GtLExampleUntypedSnapshotHook
		under: GtLExampleSnapshotHook
		do: [ :aClass | 
			| aHook aDescriptor theProblems aWorkSession |
			aRecord := aClass new asSpecDictionary.
			self assert: (aRecord includesKey: 'type') not.
			self assert: (aRecord at: 'class') equals: 'GtLExampleUntypedSnapshotHook'.
			aHook := GtLLifecycleHook fromSpecDictionary: aRecord.
			self assert: aHook class equals: aClass.
			self assert: aHook specCopy class equals: aClass.
			aDescriptor := GtLWorkSessionDescriptor
					fromDictionary: (OrderedDictionary new
							at: 'formatVersion' put: GtLWorkSessionDescriptor currentFormatVersion;
							at: 'spec'
								put: (OrderedDictionary new
										at: 'lifecycleHooks' put: {aRecord};
										yourself);
							yourself)
					directory: nil.
			self assert: aDescriptor spec lifecycleHooks first class equals: aClass.
			self assert: aDescriptor allProblems isEmpty.
			theProblems := aDescriptor spec typeProblems.
			self
				assert: theProblems
				equals: #('GtLExampleUntypedSnapshotHook declares no lifecycleHook type of its own: its records name its class').
			self assert: (GtLRecordTypes new problems includes: theProblems first).
			aWorkSession := self createdWorkSessionWith: aClass new.
			self assert: aWorkSession status state equals: GtLWorkSessionState running.
			self assert: aWorkSession problems isEmpty.
			self assert: aWorkSession spec lifecycleHooks first class equals: aClass.
			self
				assert: ((((GtLAtomicFile
						on: (aWorkSession fileNamed: GtLWorkSessionDescriptor fileName)) readJson
						at: 'spec') at: 'lifecycleHooks') first at: 'class')
				equals: 'GtLExampleUntypedSnapshotHook' ].
	self
		assert: (Smalltalk globals includesKey: #GtLExampleUntypedSnapshotHook) not.
	self assert: (Undeclared includesKey: #GtLExampleUntypedSnapshotHook) not.
	self
		assert: (GtLLifecycleHook fromSpecDictionary: aRecord) reason
		equals: #classMissing.
	^ aRecord
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> aRecordWithoutTypeReadsAsItsSingleClassRole [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a role with one class writes no type, and a record without a type reads as that class; in a role of several classes a record without a type is unresolved and kept as it is'>
	| aRecord aService anUnresolved |
	aRecord := OrderedDictionary new
			at: 'name' put: 'mcp';
			at: 'kind' put: 'mcp';
			at: 'port' put: 8300;
			at: 'options' put: OrderedDictionary new;
			yourself.
	aService := GtLServiceSpec fromSpecDictionary: aRecord.
	self assert: aService class equals: GtLServiceSpec.
	self assert: aService port equals: 8300.
	self assert: aService asSpecDictionary equals: aRecord.
	anUnresolved := GtLTypedRecord
			fromSpecDictionary: aRecord
			role: #imageSource.
	self assert: anUnresolved isResolved not.
	self assert: anUnresolved reason equals: #noType.
	self assert: anUnresolved label equals: 'imageSource record without a type'.
	self assert: anUnresolved asSpecDictionary equals: aRecord.
	^ aService
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> aRenamedTypeReadsThroughItsAlias [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a type renamed keeps its old name as an alias: a record of the old name reads as the class and is written with the new name'>
	| aHook |
	aHook := GtLLifecycleHook
			fromSpecDictionary: (OrderedDictionary new
					at: 'type' put: 'example.oldSnapshot';
					at: 'typeVersion' put: 2;
					at: 'snapshotName' put: 'nightly';
					yourself).
	self assert: aHook class equals: GtLExampleSnapshotHook.
	self assert: aHook snapshotName equals: 'nightly'.
	self assert: (aHook asSpecDictionary at: 'type') equals: 'example.snapshot'.
	^ aHook
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> aTypeVersionThatIsNotAnIntegerLeavesOnlyItsRecordUnresolved [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a record whose typeVersion is not an integer is left unresolved alone, with the reason, and written back as it is: the rest of the spec reads'>
	| aRecord aSpec |
	aRecord := OrderedDictionary new
			at: 'type' put: 'release';
			at: 'typeVersion' put: '2';
			at: 'tag' put: 'v1.1.721';
			yourself.
	aSpec := GtLWorkSessionSpec
			fromDictionary: (OrderedDictionary new
					at: 'image'
						put: (OrderedDictionary new
								at: 'source' put: aRecord;
								yourself);
					at: 'lifecycleHooks'
						put: {OrderedDictionary new
									at: 'type' put: 'example.daemon';
									yourself};
					yourself).
	self assert: aSpec imageSource isResolved not.
	self assert: aSpec imageSource reason equals: #unreadableTypeVersion.
	self
		assert: aSpec imageSource label
		equals: 'imageSource ''release'' has a typeVersion that is not an integer: ''2'''.
	self assert: aSpec lifecycleHooks first class equals: GtLExampleDaemonHook.
	self assert: ((aSpec asDictionary at: 'image') at: 'source') equals: aRecord.
	^ aSpec
]

{ #category : 'examples - running images' }
GtLWorkbenchJsonFormatExamples >> addingAServiceToAnImageWithOlderCodeIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a running image whose workbench code reads an older session.json format (its status names none, or an older one) would not find a service added to the file: Start MCP server fails before it changes anything, saying to restart the image first'>
	| aWorkSession aStatusFile aStatus anOperation theServices |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	self assert: aWorkSession runsOlderWorkbenchCode not.
	aStatusFile := aWorkSession fileNamed: GtLImageStatus fileName.
	aStatus := (GtLAtomicFile on: aStatusFile) readJson.
	aStatus removeKey: 'descriptorFormat'.
	(GtLAtomicFile on: aStatusFile) writeJson: aStatus.
	self assert: aWorkSession runsOlderWorkbenchCode.
	theServices := aWorkSession services collect: [ :each | each name ].
	anOperation := aWorkSession startMcpServer.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Check the image''s code'.
	self
		assert: anOperation summary
		equals: 'Start MCP server failed at Check the image''s code: the image runs older workbench code, which cannot read the service from session.json: restart it first'.
	self
		assert: (aWorkSession services collect: [ :each | each name ])
		equals: theServices.
	self
		assert: ((GtLWorkSessionDescriptor readFromDirectory: aWorkSession directory) spec
				services collect: [ :each | each name ])
		equals: theServices.
	^ anOperation
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> agentFolderOwnerOfAnotherSchemeIsAnotherConfiguration [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 an agent folder whose owner names a digest of another scheme matches no configuration, even with the same digest: the request says that another configuration configured the folder'>
	| anExamples aWorkbench aRequest aDigest aFolder theMatches |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aRequest := anExamples requestIn: aWorkbench.
	aDigest := aRequest spec configurationDigest.
	aFolder := anExamples usersFolderIn: aWorkbench files: OrderedDictionary new.
	theMatches := {OrderedDictionary new
				at: 'scheme' put: aRequest spec class configurationDigestScheme;
				at: 'digest' put: aDigest;
				yourself.
			OrderedDictionary new
				at: 'scheme' put: aRequest spec class configurationDigestScheme + 1;
				at: 'digest' put: aDigest;
				yourself}
			collect: [ :anOwner | 
				(GtLAtomicFile on: aFolder / GtLAgentFolder manifestFileName)
					writeJson: (OrderedDictionary new
							at: 'formatVersion' put: 1;
							at: 'files' put: OrderedDictionary new;
							at: 'configurationOwner' put: anOwner;
							yourself).
				(GtLAgentFolder directory: aFolder) isConfiguredLike: aRequest spec ].
	self assert: theMatches asArray equals: #(true false).
	aRequest useExistingAgentFolder: aFolder fullName.
	self
		assert: (aRequest validate
				anySatisfy: [ :each | 
					each text
						includesSubstring: 'configured by a work session with another configuration (' , aDigest ]).
	^ aRequest
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> agentFolderWhoseManifestCannotBeWrittenIsARequestProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 an existing agent folder whose .gtl-workbench.json is of a newer format, or cannot be read, is a problem of the request with the reason and "choose a new folder", so Create is refused before it starts instead of failing midway'>
	| anExamples aWorkbench aRequest aFolder aManifestFile aCreate theTexts |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aRequest := anExamples requestIn: aWorkbench.
	aFolder := anExamples usersFolderIn: aWorkbench files: OrderedDictionary new.
	aManifestFile := aFolder / GtLAgentFolder manifestFileName.
	(GtLAtomicFile on: aManifestFile)
		writeJson: (OrderedDictionary new
				at: 'formatVersion' put: GtLAgentFolder jsonFormat version + 1;
				at: 'files' put: OrderedDictionary new;
				yourself).
	aRequest useExistingAgentFolder: aFolder fullName.
	self
		assert: (aRequest validate collect: [ :each | each source , ': ' , each text ]) asArray
		equals: {'Agent folder: .gtl-workbench.json format '
					, (GtLAgentFolder jsonFormat version + 1) printString , ' is newer than '
					, GtLAgentFolder jsonFormat version printString
					, ': read-only: choose a new folder'}.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isRefused.
	self assert: aWorkbench workSessions isEmpty.
	aManifestFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: '{ not json' ].
	theTexts := (aRequest validate collect: [ :each | each text ]) asArray.
	self assert: theTexts size equals: 1.
	self
		assert: (theTexts first beginsWith: '.gtl-workbench.json cannot be read: ').
	self assert: (theTexts first endsWith: ': choose a new folder').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchJsonFormatExamples >> anUnreadableSettingsFileIsAProblemAndNeverWrittenOver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a settings.json that cannot be read is a problem, as other files: the workbench is made on the default settings, says how to repair the file, and never writes over it'>
	| aRoot aWorkbench aProblem |
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'maxRunningImages' put: 3;
					yourself).
	aRoot := aWorkbench layout root.
	(aRoot / 'settings.json')
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: '{"maxRunningImages": 3,' ].
	aWorkbench := GtLWorkbench root: aRoot environment: aWorkbench environment.
	self assert: aWorkbench lease acquire.
	self
		assert: aWorkbench settings maxRunningImages
		equals: GtLWorkbenchSettings new maxRunningImages.
	aProblem := aWorkbench settings readProblem.
	self assert: (aProblem beginsWith: 'settings.json is not JSON (').
	self
		assert: (aProblem
				endsWith: 'the workbench uses the default settings and never writes over the file; correct or remove '
						, (aRoot / 'settings.json') fullName
						, ', then disable and enable the workbench').
	self assert: aWorkbench saveSettings equals: aProblem.
	self assert: (aWorkbench setting: #maxRunningImages to: 4) equals: aProblem.
	self
		assert: (aRoot / 'settings.json') contents
		equals: '{"maxRunningImages": 3,'.
	aWorkbench lease release.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchJsonFormatExamples >> anUnreadableSettingsFileSaysWhatIsWrongWithIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the problem of a settings.json that cannot be read says what is wrong with the file (a folder, empty, not UTF-8 text, not JSON, not a JSON object) before how to repair it'>
	| theCases theProblems |
	theCases := {'a folder' -> [ :aFile | aFile ensureCreateDirectory ].
			'empty' -> [ :aFile | aFile ensureCreateFile ].
			'bytes'
				-> [ :aFile | 
					aFile
						binaryWriteStreamDo: [ :aStream | aStream nextPutAll: #[123 34 97 34 58 34 255 254 34 125] ] ].
			'not JSON'
				-> [ :aFile | 
					aFile
						writeStreamDo: [ :aStream | aStream nextPutAll: '{"maxRunningImages": 3,' ] ].
			'an array'
				-> [ :aFile | aFile writeStreamDo: [ :aStream | aStream nextPutAll: '[1,2]' ] ].
			'null'
				-> [ :aFile | aFile writeStreamDo: [ :aStream | aStream nextPutAll: 'null' ] ].
			'a string'
				-> [ :aFile | aFile writeStreamDo: [ :aStream | aStream nextPutAll: '"x"' ] ]}.
	theProblems := theCases
			collect: [ :aCase | 
				| aFileSystem aRoot aWorkbench |
				aFileSystem := FileSystem memory.
				aRoot := (aFileSystem / 'workbench') ensureCreateDirectory.
				aCase value value: aRoot / 'settings.json'.
				aWorkbench := GtLWorkbench
						root: aRoot
						environment: (GtLWorkbenchExamples new
								fakeEnvironmentWithHome: (aFileSystem / 'home') ensureCreateDirectory).
				aCase key
					-> (aWorkbench settings readProblem
							copyFrom: 1
							to: (aWorkbench settings readProblem indexOfSubCollection: ': the workbench uses')
									- 1) ].
	self
		assert: (theProblems collect: [ :each | each value ]) asArray
		equals: #('settings.json is a folder, not a file' 'settings.json is empty' 'settings.json is not UTF-8 text' 'settings.json is not JSON (incomplete map)' 'settings.json is not a JSON object' 'settings.json is not a JSON object' 'settings.json is not a JSON object').
	^ theProblems
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> anonymousStrategyUnder: aSuperclass declaring: theSources [
	"A strategy class that no registry but the one given it sees: anonymous, compiled without system announcements."

	| aClass |
	SystemAnnouncer uniqueInstance
		suspendAllWhile: [ aClass := aSuperclass newAnonymousSubclass.
			theSources do: [ :each | aClass class compile: each ] ].
	^ aClass
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> categoriesKeepAKeyOfANewerWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 categories.json has format version 1 and keeps a key a newer workbench added, and the collapsed categories, when this one changes the categories; a categories.json of a newer format is read and never written over'>
	| aFile aCategories aWritten |
	aFile := FileSystem memory root / 'categories.json'.
	(GtLAtomicFile on: aFile)
		writeJson: (OrderedDictionary new
				at: 'categories' put: #('test');
				at: 'assignments' put: OrderedDictionary new;
				at: 'collapsed' put: #('test');
				at: 'sortOrder' put: 'byTitle';
				yourself).
	aCategories := GtLWorkSessionCategories onFile: aFile.
	aCategories add: 'experiment'.
	aWritten := (GtLAtomicFile on: aFile) readJson.
	self assert: (aWritten at: 'formatVersion') equals: 1.
	self assert: (aWritten at: 'categories') equals: #('test' 'experiment').
	self assert: (aWritten at: 'sortOrder') equals: 'byTitle'.
	self assert: (aWritten at: 'collapsed') equals: #('test').
	GtLFileFormatExamples new rewrite: aFile asFormat: 2.
	aCategories := GtLWorkSessionCategories onFile: aFile.
	self assert: aCategories names asArray equals: #('test' 'experiment').
	self
		assert: aCategories readProblem
		equals: 'categories.json format 2 is newer than 1: read-only'.
	self
		assert: ([ aCategories add: 'third'.
			false ] on: Error do: [ :anError | true ]).
	self
		assert: ((GtLAtomicFile on: aFile) readJson at: 'categories')
		equals: #('test' 'experiment').
	^ aCategories
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> configuredStrategies [
	"Strategies whose optional parameters are set: those of a request whose image writes the agent configuration and whose servers come from the agent folder, a conversation to continue and Claude settings that leave a setting to the agent folder."

	| aConfigurationExamples aRequest aContinued |
	aConfigurationExamples := GtLWorkbenchAgentImageConfigurationExamples new.
	aRequest := aConfigurationExamples
			requestIn: GtLWorkbenchExamples new memoryWorkbench
			writer: aConfigurationExamples clientWriter.
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	aContinued := GtLWorkbenchContinueConversationExamples new
			requestContinuingIn: GtLWorkbenchContinueConversationExamples new
					workbenchWithAConversationOfADeletedFolder.
	^ (aRequest spec allStrategies
		flatCollect: [ :each | each withAllSubRecords ])
		, {aContinued conversationToContinue.
				GtLClaudeCodeSettings new
					leaveToAgentFolder: 'permissionMode';
					yourself}
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> createdWorkSessionWith: aLifecycleHook [
	"A work session of the fake profile created with aLifecycleHook."

	| aRequest anOperation |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aRequest draftSpec lifecycleHooks add: aLifecycleHook.
	anOperation := aRequest workbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	^ anOperation workSession
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> everyTypedRecordHasAUniqueTypeInItsRole [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 every typed record class declares its own type in its role, workbench, example and client-shaped classes alike: no type or alias names two classes of a role, no concrete class goes without one, client types have a namespace; the same name can mean other classes in other roles'>
	| theTypes |
	theTypes := GtLRecordTypes new
			builtInPackageNames: GtLWorkbenchPackages workbenchPackageNames;
			yourself.
	self
		assert: theTypes problems isEmpty
		description: [ theTypes problems printString ].
	self
		assert: (theTypes classOfType: 'release' in: #imageSource)
		equals: GtLReleaseImageSource.
	self
		assert: (theTypes classOfType: 'block' in: #imageSource)
		equals: GtLBlockImageSource.
	self
		assert: (theTypes classOfType: 'block' in: #startupStep)
		equals: GtLBlockStartupAction.
	self
		assert: (theTypes classOfType: 'detached' in: #launchMode)
		equals: GtLDetachedLaunchMode.
	self assert: (theTypes classOfType: 'release' in: #startupStep) isNil.
	self assert: (theTypes untypedClassIn: #service) equals: GtLServiceSpec.
	self assert: (theTypes untypedClassIn: #imageSource) isNil.
	^ theTypes
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> everyVersionedFileDeclaresItsFormat [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 every versioned file of the workbench declares its format on its class (<gtLJsonFormat:>): every method of the workbench that writes a formatVersion takes it from a declared format, and the workbench''s Formats view lists each file with its kind, its version, the steps from older versions and what happens to a file a newer workbench wrote; a durable file is read and written through its format (GtLJsonFile)'>
	| theFormats theWriters theUndeclared aDescriptor |
	theFormats := GtLFileFormat declaredFormats.
	theWriters := self methodsThatWriteAFormatVersion.
	self assert: theWriters size > 5.
	theUndeclared := theWriters
			reject: [ :each | self takesItsVersionFromAFormat: each ].
	self
		assert: theUndeclared isEmpty
		description: [ 'a formatVersion that no declared format gives: ' , theUndeclared printString ].
	self
		assert: (theFormats collect: [ :each | each name ]) asSet size
		equals: theFormats size.
	self
		assert: (theFormats
				allSatisfy: [ :each | #(#durable #record #lenient) includes: each kind ]).
	aDescriptor := theFormats detect: [ :each | each name = 'session.json' ].
	self
		assert: ((theFormats reject: [ :each | each name = 'settings.json' ])
				allSatisfy: [ :each | each stepsDescription isEmpty ]).
	self
		assert: (theFormats detect: [ :each | each name = 'settings.json' ]) stepsDescription notEmpty.
	self
		assert: aDescriptor newerFilePolicy
		equals: 'read, not written over unless it says it is compatible'.
	self
		assert: (theFormats detect: [ :each | each name = 'baseline' ]) newerFilePolicy
		equals: 'left out by its readers, with a problem'.
	self
		assert: (theFormats detect: [ :each | each name = 'startup-status.json' ])
				newerFilePolicy
		equals: 'read leniently, with a problem'.
	self
		assert: (GtLWorkSessionDescriptor jsonFileIn: FileSystem memory root) format version
		equals: aDescriptor version.
	^ theFormats
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> extraKeyPaths [
	"Where a newer workbench or a client adds a key to session.json, with the value it adds; and an origin that is not a record, as another writer may leave, which is kept as it is."

	^ {#('clientVersion') -> '2027.1'.
		#('spec' 'clientSpec') -> 'kept'.
		#('spec' 'image' 'window') -> 'later'.
		#('spec' 'image' 'source' 'clientSource') -> 'kept'.
		#('spec' 'image' 'services' 1 'clientService') -> 'kept'.
		#('spec' 'image' 'startupSteps' 1 'clientOption') -> true.
		#('spec' 'agent' 'clientAgent') -> 1.
		#('spec' 'agent' 'kind' 'clientKind') -> 'kept'.
		#('spec' 'agent' 'kind' 'settings' 'fastMode') -> 'on'.
		#('spec' 'agent' 'kind' 'setup' 'clientSetup') -> 'kept'.
		#('spec' 'agent' 'launchMode' 'clientLaunch') -> 'kept'.
		#('spec' 'agent' 'configurationParts' 1 'clientPart') -> 'kept'.
		#('spec' 'agent' 'environment' 'clientEnvironment') -> 'kept'.
		#('spec' 'agent' 'folderPolicy' 'clientPolicy') -> 'kept'.
		#('spec' 'lifecycleHooks' 1 'clientHook') -> 'kept'.
		#('installation' 'clientInstallation') -> 'kept'.
		#('imageProcess' 'clientProcess') -> 'kept'.
		#('imageProcess' 'identity' 'clientIdentity') -> 'kept'.
		#('conversations' 1 'clientOrigin') -> 'kept'.
		#('conversations' 1 'origin') -> 'profile'.
		#('conversations' 1 'runs' 1 'clientRun') -> 'kept'.
		#('appearance' 'agentColorSource') -> 'transcript'.
		#('portPlan' 'clientPlan') -> 'kept'.
		#('lastOutcome' 'clientOutcome') -> 'kept'}
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> freshRootWritesEveryFileInTheCurrentVersionOfItsFormat [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a fresh workbench root taken through Create, Stop, Start, a setting, a folded category and Delete, and the workbench agent''s folder, hold every file of the workbench in the current version of its declared format; no other JSON file there, such as Claude''s own in .claude, names a formatVersion'>
	| aWorkSession aWorkbench aSecond theFiles theFormats theVersions |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkSession startImage isDone.
	self assert: (aWorkbench setting: #maxRunningImages to: 4) isNil.
	aWorkbench categories
		add: 'Parser';
		put: aWorkSession into: 'Parser';
		fold: 'Parser' collapsed: true.
	aSecond := (aWorkbench create: (GtLWorkbenchExamples new requestIn: aWorkbench))
			workSession.
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	self assert: aSecond delete isDone.
	theFiles := aWorkbench layout root allFiles
			, (aWorkbench workbenchAgent prepareFolderForMcpPort: 8349) manifestFile parent
					allFiles select: [ :each | each extension = 'json' ].
	theFormats := GtLFileFormat declaredFormats.
	theVersions := theFiles
			collect: [ :aFile | 
				| aDictionary aFormat |
				aDictionary := (GtLAtomicFile on: aFile) readJson.
				aFormat := (aFile path segments includes: '.claude')
						ifFalse: [ theFormats
								detect: [ :each | 
									(each name copyWithRegex: '<[^>]*>' matchesReplacedWith: '*')
										match: aFile basename ]
								ifNone: [ nil ] ].
				aFormat
					ifNil: [ self
							assert: (aDictionary includesKey: 'formatVersion') not
							description: [ aFile fullName , ' names a formatVersion but no declared format' ] ]
					ifNotNil: [ self
							assert: (aDictionary at: aFormat versionKey)
							equals: aFormat version ].
				aFile fullName -> (aFormat ifNotNil: [ aFormat version ]) ].
	self
		assert: ((theVersions select: [ :each | each value notNil ])
				collect: [ :each | each key asFileReference basename ]) asSet
		equals: #('session.json' 'settings.json' 'categories.json' '.gtl-workbench.json' 'startup-status.json' 'agent-configuration.json' '.gtl-image-configuration.json')
				asSet.
	^ theVersions
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> in: aDictionary at: aPath [
	^ aPath
		inject: aDictionary
		into: [ :aValue :aKey | 
			aValue
				ifNotNil: [ aKey isString
						ifTrue: [ aValue at: aKey ifAbsent: [ nil ] ]
						ifFalse: [ aValue at: aKey ] ] ]
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> in: aDictionary at: aPath put: aValue [
	(self in: aDictionary at: aPath allButLast) at: aPath last put: aValue
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> methodsThatWriteAFormatVersion [
	"The methods of the workbench packages, not their examples, whose code names the key formatVersion."

	^ (GtLWorkbenchPackages loadedPackages flatCollect: [ :each | each methods ])
		select: [ :each | 
			| aClass |
			aClass := each methodClass instanceSide.
			(aClass name endsWith: 'Examples') not
				and: [ (aClass inheritsFrom: GtLFormatMigration) not
						and: [ aClass ~= GtLFileFormat
								and: [ each sourceCode includesSubstring: '''formatVersion''' ] ] ] ]
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> newerRecordVersionIsKeptUnresolved [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a record of a newer type version than its loaded class reads is not read by that class: it stays unresolved, named as written in a newer format, and is written back as it is'>
	| aRecord aSource |
	aRecord := OrderedDictionary new
			at: 'type' put: 'release';
			at: 'typeVersion' put: 9;
			at: 'tag' put: 'v2.0.0';
			yourself.
	aSource := GtLImageSource fromSpecDictionary: aRecord.
	self assert: aSource isResolved not.
	self assert: aSource reason equals: #newerTypeVersion.
	self
		assert: aSource label
		equals: 'imageSource ''release'' written in a newer format (9)'.
	self assert: (aSource problemsFor: nil) equals: {aSource label}.
	self assert: aSource asSpecDictionary equals: aRecord.
	^ aSource
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> noStrategyWritesAReservedKey [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 type, typeVersion and class are reserved in a strategy record: no persisted strategy writes one of them as a parameter, neither a new one nor one whose optional parameters are set'>
	| theWriters theConfigured theProbed |
	theWriters := GtLRecordTypes new rows collect: [ :each | each value ].
	self
		assert: (theWriters
				includesAll: {GtLServiceSpec.
						GtLClaudeCodeSettings.
						GtLReleaseImageSource}).
	theConfigured := self configuredStrategies.
	self
		assert: ((theConfigured flatCollect: [ :each | (self parametersOf: each) keys ]) asSet
				includesAll: #('page' 'writer' 'mcpDelivery' 'fromAgentFolder' 'conversationId' 'transcript')).
	theProbed := (theWriters collect: [ :each | each new ]) , theConfigured.
	theProbed
		do: [ :aStrategy | 
			self
				assert: ((self parametersOf: aStrategy) keys includesAny: GtLRecordTypes reservedKeys)
						not
				description: [ aStrategy class name , ' writes a reserved key' ] ].
	^ theProbed
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> olderRecordOfAClientTypeIsMigratedByItsClass [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a client changes its own record without a workbench file version: its class declares a type version and the steps from older ones; an older record is migrated when read and written in the new version'>
	| aHook aRecord |
	aRecord := OrderedDictionary new
			at: 'type' put: 'example.snapshot';
			at: 'snapshot' put: 'nightly';
			yourself.
	aHook := GtLLifecycleHook fromSpecDictionary: aRecord.
	self assert: aHook snapshotName equals: 'nightly'.
	self
		assert: aHook asSpecDictionary
		equals: (OrderedDictionary new
				at: 'type' put: 'example.snapshot';
				at: 'typeVersion' put: 2;
				at: 'snapshotName' put: 'nightly';
				yourself).
	self assert: (aRecord includesKey: 'snapshot').
	^ aHook
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> parametersOf: aStrategy [
	| theParameters |
	theParameters := OrderedDictionary new.
	aStrategy writeSpecParametersTo: theParameters.
	^ theParameters
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> recordsAndRequestsNameTheirFormat [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the files written once carry their format version from now on: a trash entry (whose kind is always written, delete or refresh), an apply report and the worker export for outside tools'>
	| aWorkSession anEntry aMarker aReport |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	anEntry := GtLTrashEntry
			on: (aWorkSession workbench layout root / 'trash' / 'entry-1') ensureCreateDirectory
			host: aWorkSession environment host.
	anEntry markFor: aWorkSession workbench withAgentFolder: false.
	aMarker := (GtLAtomicFile on: anEntry marker) readJson.
	self assert: (aMarker at: 'formatVersion') equals: 1.
	self assert: (aMarker at: 'kind') equals: 'delete'.
	self assert: anEntry isRefresh not.
	aReport := (GtLChangesApplyReport new
			appliedAt: (DateAndTime fromString: '2026-12-09T10:00:00+01:00');
			yourself) asDictionary.
	self assert: (aReport at: 'formatVersion') equals: 1.
	self
		assert: ((GtLWorkerJsonExport new exportOf: aWorkSession) at: 'formatVersion')
		equals: 1.
	^ aMarker
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> registryProblemsNameEachBrokenDeclaration [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the registry of strategy types names each declaration that would make a record ambiguous or fragile: a role declared by two roots, a name (type or alias) of two classes of a role, whose records are refused (kept unresolved) rather than read as either class, a client type without a vendor.name namespace; a registry built on given classes shows them without touching the workbench''s own'>
	| aRoot anotherRoot aFirst aSecond aClient theTypes theProblems aRefused |
	aRoot := self
			anonymousStrategyUnder: GtLTypedRecord
			declaring: #('jsonRole ^ #exampleProbe' 'isAbstract ^ true').
	anotherRoot := self
			anonymousStrategyUnder: GtLTypedRecord
			declaring: #('jsonRole ^ #exampleProbe' 'isAbstract ^ true').
	aFirst := self
			anonymousStrategyUnder: aRoot
			declaring: #('jsonType ^ ''example.first''' 'isAbstract ^ false').
	aSecond := self
			anonymousStrategyUnder: aRoot
			declaring: #('jsonType ^ ''example.second''' 'jsonTypeAliases ^ #(''example.first'')' 'isAbstract ^ false').
	aClient := self
			anonymousStrategyUnder: aRoot
			declaring: #('jsonType ^ ''plain''' 'isAbstract ^ false').
	theTypes := GtLRecordTypes
			on: {aRoot.
					anotherRoot.
					aFirst.
					aSecond.
					aClient}.
	self assert: theTypes roles equals: #(#exampleProbe).
	theProblems := theTypes problems.
	self assert: theProblems size = 3 description: [ theProblems printString ].
	self
		assert: (theProblems first beginsWith: 'exampleProbe is declared by several roots: ').
	self
		assert: (theProblems second beginsWith: 'exampleProbe: ''example.first'' names both ').
	self
		assert: (theProblems third
				endsWith: 'is a client class: its type ''plain'' needs a vendor.name namespace').
	self assert: (theTypes classOfType: 'example.first' in: #exampleProbe) isNil.
	aRefused := theTypes
			recordFrom: (Dictionary new
					at: 'type' put: 'example.first';
					yourself)
			role: #exampleProbe.
	self assert: aRefused isResolved not.
	self assert: aRefused reason equals: #duplicateType.
	self
		assert: aRefused label
		equals: 'exampleProbe type ''example.first'' is named by more than one class'.
	self
		assert: (theTypes classOfType: 'example.second' in: #exampleProbe)
		equals: aSecond.
	self assert: (GtLRecordTypes new roles includes: #exampleProbe) not.
	self
		assert: (GtLRecordTypes new
				builtInPackageNames: GtLWorkbenchPackages workbenchPackageNames;
				problems) isEmpty.
	^ theTypes
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> settingsCarryTheirFormatVersionAndANewerFileIsNotWrittenOver [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 settings.json has its format version and keeps the keys this workbench does not know; a settings.json of a newer format is read and never written over: a change of a setting answers why instead of raising, and the quit policy goes on without saving'>
	| aRoot aWorkbench aWritten aProblem aVersion |
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (OrderedDictionary new
					at: 'maxRunningImages' put: 3;
					at: 'mcpPortRange' put: #(8300 8349);
					yourself).
	aRoot := aWorkbench layout root.
	aVersion := GtLWorkbenchSettings jsonFormat version.
	self assert: aWorkbench lease acquire.
	self assert: aWorkbench settings maxRunningImages equals: 3.
	self assert: aWorkbench settings readProblem isNil.
	self assert: aWorkbench saveSettings isNil.
	aWritten := (GtLAtomicFile on: aRoot / 'settings.json') readJson.
	self assert: aWritten keys first equals: 'formatVersion'.
	self assert: (aWritten at: 'formatVersion') equals: aVersion.
	self assert: (aWritten at: 'mcpPortRange') equals: #(8300 8349).
	aWritten at: 'formatVersion' put: aVersion + 1.
	(GtLAtomicFile on: aRoot / 'settings.json') writeJson: aWritten.
	aWorkbench lease release.
	aWorkbench := GtLWorkbench root: aRoot environment: aWorkbench environment.
	self assert: aWorkbench lease acquire.
	self assert: aWorkbench settings maxRunningImages equals: 3.
	aProblem := aWorkbench settings readProblem.
	self
		assert: aProblem
		equals: 'settings.json format ' , (aVersion + 1) printString , ' is newer than '
				, aVersion printString , ': read-only'.
	self assert: aWorkbench saveSettings equals: aProblem.
	self
		assert: (aWorkbench
				change: (GtLWorkbenchSettings named: #maxRunningImages ifNone: [ nil ])
				to: '4')
		equals: aProblem.
	self assert: (aWorkbench setting: #stopAllAtNextQuit to: true) equals: aProblem.
	self
		assert: (GtLWorkbenchActivation workbench: aWorkbench imageDirectory: aRoot)
				applyQuitPolicy isEmpty.
	self
		assert: (GtLAtomicFile on: aRoot / 'settings.json') readJson
		equals: aWritten.
	aWorkbench lease release.
	^ aWorkbench
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> settingsOfFormatOneGetTheKeysOfTheRename [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a settings.json of format 1, written before the workbench image rename, is read with its four renamed keys: one migration step renames them'>
	| aFormat aSettings |
	aFormat := GtLWorkbenchSettings jsonFormat.
	aSettings := GtLWorkbenchSettings
			fromDictionary: (Dictionary new
					at: aFormat versionKey put: 1;
					at: 'managerMcpPort' put: 8123;
					at: 'stopSessionsOnQuit' put: true;
					yourself).
	self assert: aSettings workbenchToolsPort equals: 8123.
	self assert: aSettings stopWorkSessionsOnQuit.
	self
		assert: (aSettings asDictionary keys
				includesAny: #('managerMcpPort' 'managerAgentFolder' 'managerAgentSkillPages' 'stopSessionsOnQuit')) not.
	self assert: (aSettings asDictionary at: aFormat versionKey) equals: 3.
	^ aSettings
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> settingsOfFormatTwoNameTheOfferedSetupTypesByTheirChoice [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a settings.json of format 2 is read with the offered setup types named by their form choice: one migration step makes plain and agentFolder of claudeSignInTypes none and agentFolder of codexSignInTypes codexHome, and the next write keeps those names'>
	<gtLRequirement: 'agent-workbench/request-14.3 a settings.json of format 2 whose claudeSignInTypes names plain, agentFolder and bedrock offers None and Bedrock, each once; a Codex name that becomes a type already offered counts once too'>
	| aFormat aWorkbench aJson |
	aFormat := GtLWorkbenchSettings jsonFormat.
	aWorkbench := GtLWorkbenchExamples new
			memoryWorkbenchWithSettings: (Dictionary new
					at: aFormat versionKey put: 2;
					at: 'claudeSignInTypes' put: #('plain' 'agentFolder' 'bedrock');
					at: 'codexSignInTypes' put: #('agentFolder' 'codexHome');
					yourself).
	self
		assert: ((aWorkbench offeredSetupTypeChoicesOf: GtLClaudeCodeAgentKind)
				collect: [ :each | each key ]) asArray
		equals: #(#none #bedrock).
	self
		assert: (aWorkbench settings setupTypesOf: GtLCodexAgentKind)
		equals: #(#codexHome).
	self assert: (aWorkbench changeSettingAt: #maxRunningImages to: '3') isNil.
	aJson := (GtLAtomicFile on: aWorkbench layout settingsFile) readJson.
	self assert: (aJson at: aFormat versionKey) equals: 3.
	self
		assert: (aJson at: 'claudeSignInTypes') asArray
		equals: #('none' 'bedrock').
	self assert: (aJson at: 'codexSignInTypes') asArray equals: #('codexHome').
	^ aWorkbench
]

{ #category : 'examples - other files' }
GtLWorkbenchJsonFormatExamples >> startupFailureStatusCarriesItsProtocolVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 the startup script writes a failed status itself when the workbench code does not load: that status names the protocol of startup-status.json too'>
	| aWorkSession aScript |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aScript := (aWorkSession fileNamed: 'startup.st') contents.
	self
		assert: (aScript
				includesSubstring: 'at: ''protocolVersion'' put: ' , GtLImageStatus protocolVersion printString
						, ';').
	self assert: (aScript includesSubstring: '{protocolVersion}') not.
	^ aScript
]

{ #category : 'examples' }
GtLWorkbenchJsonFormatExamples >> stepRecordWithAValueOfTheWrongKindIsKeptWithItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a strategy record its class cannot read, such as a startup step with a value of the wrong kind, is kept verbatim with the reason and fails as a step; reading it never raises'>
	| aStep |
	aStep := GtLRecordTypes new
			recordFrom: (OrderedDictionary new
					at: 'type' put: 'writeAgentConfiguration';
					at: 'editedFiles' put: 42;
					yourself)
			role: #startupStep.
	self assert: aStep isResolved not.
	self assert: aStep reason equals: #unreadable.
	self
		assert: (aStep problem
				beginsWith: 'startupStep ''writeAgentConfiguration'' cannot be read: ').
	self assert: (aStep asSpecDictionary at: 'editedFiles') equals: 42.
	self assert: aStep isFatal.
	^ aStep
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> takesItsVersionFromAFormat: aMethod [
	"It sends a selector that declares a format (<gtLJsonFormat:>), or asks a format it holds for its version."

	| theDeclaring |
	theDeclaring := (Pragma allNamed: #gtLJsonFormat:)
			collect: [ :each | each methodSelector ]
			as: Set.
	^ aMethod messages
		anySatisfy: [ :each | (theDeclaring includes: each) or: [ #(#version) includes: each ] ]
]

{ #category : 'examples - unknown keys' }
GtLWorkbenchJsonFormatExamples >> unknownKeysSurviveARoundTripInEveryRecord [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a key that a newer workbench or a client wrote into session.json survives when this workbench image reads the file and writes it again, in every record it reads into an object: the top, the spec and its image and agent groups, the image source, a service, a startup step, the agent kind with its settings and its setup, the launch mode, a configuration part, the agent environment, the agent folder policy, a lifecycle hook, the installation, the image process and its identity, a conversation, a run and its latest event, the appearance, the port plan and the last outcome'>
	| aWorkSession aFile aDictionary aWritten |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aFile := aWorkSession fileNamed: GtLWorkSessionDescriptor fileName.
	aDictionary := (GtLAtomicFile on: aFile) readJson.
	(aDictionary at: 'spec')
		at: 'lifecycleHooks'
		put: {GtLExampleSnapshotHook new asSpecDictionary}.
	self extraKeyPaths
		do: [ :each | 
			self assert: (self in: aDictionary at: each key) isNil.
			self
				in: aDictionary
				at: each key
				put: each value ].
	(GtLAtomicFile on: aFile) writeJson: aDictionary.
	aWorkSession workbench refresh.
	self assert: (aWorkSession descriptor unknownKeys includesKey: 'clientVersion').
	aWorkSession writeDescriptor.
	aWritten := (GtLAtomicFile on: aFile) readJson.
	self extraKeyPaths
		do: [ :each | 
			self
				assert: (self in: aWritten at: each key) = each value
				description: [ (' ' join: (each key collect: [ :aKey | aKey asString ])) , ' was lost' ] ].
	self
		assert: ((GtLAgentEvent
				fromDictionary: (OrderedDictionary new
						at: 'kind' put: 'ended';
						at: 'clientEvent' put: 'kept';
						yourself)
				launchId: 'run1') asDictionary at: 'clientEvent')
		equals: 'kept'.
	^ aWritten
]

{ #category : 'examples - types' }
GtLWorkbenchJsonFormatExamples >> unknownTypeIsKeptVerbatimWithItsRole [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a record whose type no loaded class of its role declares (a client package that is not loaded) is unresolved with its role and the reason, a problem of the spec, and is written back as it is'>
	| aRecord aSpec aHook |
	aRecord := OrderedDictionary new
			at: 'type' put: 'client.snapshot';
			at: 'store' put: 'nightly';
			yourself.
	aSpec := GtLWorkSessionSpec
			fromDictionary: (OrderedDictionary new
					at: 'lifecycleHooks' put: {aRecord};
					yourself).
	aHook := aSpec lifecycleHooks first.
	self assert: aHook isResolved not.
	self assert: aHook role equals: #lifecycleHook.
	self assert: aHook reason equals: #unknownType.
	self assert: aHook label equals: 'Unknown lifecycleHook type ''client.snapshot'''.
	self assert: (aSpec unresolvedStrategies includes: aHook).
	self assert: (aSpec asDictionary at: 'lifecycleHooks') first equals: aRecord.
	^ aSpec
]

{ #category : 'private' }
GtLWorkbenchJsonFormatExamples >> withClassNamed: aSymbol under: aSuperclass do: aBlock [
	"A client class that exists only while aBlock runs; it is created and removed without system announcements, so no change is logged and no tool caches it, and its name, a class of examples only, is never left in Undeclared."

	| aClass |
	SystemAnnouncer uniqueInstance
		suspendAllWhile: [ aClass := (aSuperclass << aSymbol)
					tag: 'Examples';
					package: 'Gt4Llm-Workbench';
					install ].
	^ [ aBlock value: aClass ]
		ensure: [ SystemAnnouncer uniqueInstance suspendAllWhile: [ aClass removeFromSystem ].
			Undeclared removeKey: aSymbol ifAbsent: [ nil ] ]
]
