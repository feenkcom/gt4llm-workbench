"
I am the spec of one work session: what its image and its agent are made of. A request edits a draft of me (GtLWorkSessionRequest>>#draftSpec) and copies it at creation as a snapshot made from a profile and the request, written into session.json and read back on every rescan and in the session image, never rebuilt from the profile catalog. I am grouped into image (what the session image reads and runs) and agent (what the manager starts). Every strategy is persisted as its type and parameters (GtLWorkbenchStrategy); environment variables are stored by name and source, never by value. Of the MCP servers I keep only what the services do not say: the servers the image does not serve (mcpServers) and the names of the image's MCP services the agents do not get (disabledMcpServices).
"
Class {
	#name : 'GtLWorkSessionSpec',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'imageSource',
		'services',
		'startupSteps',
		'managerHooks',
		'agentKind',
		'launchMode',
		'terminalApplication',
		'controlChannelKind',
		'configurationParts',
		'codeTransfer',
		'agentEnvironment',
		'agentFolderPolicy',
		'agentFolder',
		'bootstrapPackages',
		'vmMode',
		'initialWorlds',
		'managesSessions',
		'profileName',
		'profileDigest',
		'saveOnStop',
		'mcpServers',
		'disabledMcpServices',
		'unknownImageKeys',
		'unknownAgentKeys',
		'codeSync'
	],
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkSessionSpec class >> configurationDigestScheme [
	"2: the digest of the agent kind's and the configuration parts' records with types. An owner of another scheme matches no configuration (GtLAgentFolder>>isConfiguredLike:)."

	^ 2
]

{ #category : 'instance creation' }
GtLWorkSessionSpec class >> fromDictionary: aDictionary [
	^ self new readFrom: aDictionary
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> addStartupStepBeforeAgentConfiguration: aStep [
	"A step added to a work session goes before the first step that writes the agent configuration, so that its entries name the port the step binds."

	| theSteps anIndex |
	theSteps := self startupSteps asOrderedCollection copy.
	anIndex := theSteps findFirst: [ :each | each isAgentConfigurationStep ].
	anIndex = 0
		ifTrue: [ theSteps add: aStep ]
		ifFalse: [ theSteps add: aStep beforeIndex: anIndex ].
	self startupSteps: theSteps
]

{ #category : 'validating' }
GtLWorkSessionSpec >> agentConfigurationProblems [
	"Why the steps that write the agent folder cannot run as they stand: one before a step that starts an MCP service of the image (its entries would not name the port that service binds), a writer whose code the session image does not get, two steps with writers of one type (they would share one record of the folder). A step alone says its own problems (problemsFor:)."

	| theProblems theSteps theTypes |
	theProblems := OrderedCollection new.
	theSteps := self startupSteps asArray.
	theTypes := Bag new.
	theSteps
		doWithIndex: [ :aStep :anIndex | 
			aStep isAgentConfigurationStep
				ifTrue: [ ((theSteps allButFirst: anIndex)
						select: [ :each | self startsAnMcpService: each ])
						do: [ :each | 
							theProblems
								add: aStep label , ' runs before ' , each label
										, ': move it after the steps that start the MCP services, so that its entries name the ports they bind' ].
					(aStep writer notNil and: [ aStep writer isResolved ])
						ifTrue: [ (self imageGetsCodeOfPackageNamed: aStep writer class package name)
								ifFalse: [ theProblems
										add: 'the session image does not get the code of ' , aStep writer label
												, ' (package ' , aStep writer class package name , ')' ].
							theTypes add: aStep writer class jsonType ] ] ].
	theTypes asSet
		do: [ :aType | 
			(theTypes occurrencesOf: aType) > 1
				ifTrue: [ theProblems
						add: 'two steps write the agent configuration with a writer of type ' , aType
								, ': the session image keeps one record of the folder per work session and writer type' ] ].
	^ theProblems asArray
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentConfigurationSource [
	"Who writes the workbench's own configuration into the agent folder, as the startup steps say (writesBuiltInConfigurationInTheImage)."

	^ self writesBuiltInConfigurationInTheImage
		ifTrue: [ GtLSessionImageAgentConfigurationSource new ]
		ifFalse: [ GtLManagerAgentConfigurationSource new ]
]

{ #category : 'converting' }
GtLWorkSessionSpec >> agentDictionary [
	^ GtLPersistedKeys add: self unknownAgentKeys to: self writtenAgentDictionary
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentEnvironment [
	^ agentEnvironment
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentEnvironment: aValue [
	agentEnvironment := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentFolder [
	^ agentFolder
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentFolder: aValue [
	agentFolder := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentFolderPolicy [
	^ agentFolderPolicy
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentFolderPolicy: aValue [
	agentFolderPolicy := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentKind [
	^ agentKind
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentKind: aValue [
	agentKind := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> agentMcpServiceName [
	"The MCP service of the image a launch gives the agents unless it chooses one: the first the agents get."

	^ (self services
		detect: [ :each | each kind = #mcp and: [ (self disabledMcpServices includes: each name) not ] ]
		ifNone: [ nil ]) ifNotNil: [ :aService | aService name ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> allStrategies [
	^ (OrderedCollection new
		addAll: {imageSource.
				codeSync};
		addAll: self services;
		addAll: self startupSteps;
		addAll: self managerHooks;
		addAll: {agentKind.
				launchMode.
				terminalApplication.
				controlChannelKind};
		addAll: self configurationParts;
		addAll: {codeTransfer.
				agentEnvironment.
				agentFolderPolicy};
		addAll: self mcpServers;
		yourself) reject: [ :each | each isNil ]
]

{ #category : 'converting' }
GtLWorkSessionSpec >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> bootstrapPackages [
	"The packages a fresh session image loads: the session package, the ones the spec names, and the package of every image-side strategy, derived so a client step cannot be lost."

	| theNames |
	theNames := (bootstrapPackages
			ifNil: [ bootstrapPackages := OrderedCollection with: 'Gt4Llm-Workbench-Session' ])
			copy asOrderedCollection.
	self imageSideStrategies
		do: [ :each | 
			| aName |
			aName := each class package name asString.
			(theNames includes: aName) ifFalse: [ theNames add: aName ] ].
	^ theNames
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> bootstrapPackages: aValue [
	bootstrapPackages := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> chosenCodeSync [
	"The code sync the spec says, or nil: a profile template that leaves it to the image source (GtLWorkSessionRequest>>codeSync)."

	^ codeSync
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> codeSync [
	"How the workbench code reaches the session image; a spec that names none pushes."

	^ codeSync ifNil: [ GtLPushCodeSync new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> codeSync: aCodeSync [
	codeSync := aCodeSync
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> codeTransfer [
	^ codeTransfer
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> codeTransfer: aValue [
	codeTransfer := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> configurationDigest [
	^ GtLAtomicFile
		digestOf: (GtLAtomicFile
				jsonStringOf: {self dictionaryOf: agentKind.
						self dictionariesOf: self configurationParts})
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> configurationParts [
	^ configurationParts ifNil: [ configurationParts := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> configurationParts: aValue [
	configurationParts := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> controlChannelKind [
	^ controlChannelKind
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> controlChannelKind: aValue [
	controlChannelKind := aValue
]

{ #category : 'private' }
GtLWorkSessionSpec >> dictionariesOf: aCollection [
	^ (aCollection collect: [ :each | each asSpecDictionary ]) asArray
]

{ #category : 'private' }
GtLWorkSessionSpec >> dictionaryOf: aStrategy [
	^ aStrategy ifNotNil: [ aStrategy asSpecDictionary ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> disabledMcpServices [
	^ disabledMcpServices ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> disabledMcpServices: aCollection [
	disabledMcpServices := aCollection asArray
]

{ #category : 'gt-extensions' }
GtLWorkSessionSpec >> gtJsonFor: aView [
	<gtView>
	^ aView textEditor
		title: 'JSON';
		priority: 20;
		question: 'What exactly is persisted for this spec in session.json?';
		aptitude: BrGlamorousCodeEditorAptitude;
		text: [ self jsonString ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionSpec >> gtStrategiesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Strategies';
		priority: 10;
		question: 'Which strategies will this work session use, under which role and type are they persisted, and are all their classes loaded?';
		items: [ self allStrategies flatCollect: [ :each | each withAllSubStrategies ] ];
		column: 'Strategy' text: [ :each | each label ];
		column: 'Role'
			text: [ :each | each roleName ]
			width: 130;
		column: 'Type'
			text: [ :each | 
				each jsonType
					ifNil: [ each typeProblem
							ifNil: [ '' ]
							ifNotNil: [ '(its class name)' asRopedText foreground: Color orange ] ] ]
			width: 130;
		column: 'Class'
			text: [ :each | 
				each isResolved
					ifTrue: [ each class name ]
					ifFalse: [ 'not resolved' asRopedText foreground: Color red ] ]
]

{ #category : 'testing' }
GtLWorkSessionSpec >> hasAgentConfigurationSteps [
	"A startup step writes (part of) the agent configuration at every start of the image."

	^ self startupSteps anySatisfy: [ :each | each isAgentConfigurationStep ]
]

{ #category : 'converting' }
GtLWorkSessionSpec >> imageDictionary [
	^ GtLPersistedKeys add: self unknownImageKeys to: self writtenImageDictionary
]

{ #category : 'validating' }
GtLWorkSessionSpec >> imageGetsCodeOfPackageNamed: aPackageName [
	"Whether the session image runs with the code of the package: the startup script loads every bootstrap package, or, when the image keeps its workbench code, the bootstrap packages the image lacks."

	^ self bootstrapPackages includes: aPackageName
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> imageSideStrategies [
	"The strategies the session image runs itself, with those they hold (the writer of a step); an unresolved one is a problem of the spec already."

	^ (self startupSteps select: [ :each | each isResolved ])
		flatCollect: [ :each | each withAllSubStrategies select: [ :aStrategy | aStrategy isResolved ] ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> imageSource [
	^ imageSource
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> imageSource: aValue [
	imageSource := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> initialWorlds [
	^ initialWorlds ifNil: [ initialWorlds := #none ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> initialWorlds: aValue [
	initialWorlds := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> jsonString [
	^ GtLAtomicFile jsonStringOf: self asDictionary
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> launchMode [
	^ launchMode
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> launchMode: aValue [
	launchMode := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> managerHooks [
	^ managerHooks ifNil: [ managerHooks := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> managerHooks: aValue [
	managerHooks := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> managesSessions [
	^ managesSessions ifNil: [ managesSessions := false ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> managesSessions: aValue [
	managesSessions := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> mcpServers [
	"The MCP servers that the session image does not serve, as strategies: in the session image they stay unresolved, since nothing there uses them."

	^ mcpServers ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> mcpServers: aCollection [
	mcpServers := aCollection asArray
]

{ #category : 'printing' }
GtLWorkSessionSpec >> printOn: aStream [
	aStream
		nextPutAll: 'Spec from ';
		nextPutAll: (profileName ifNil: [ '(no profile)' ])
]

{ #category : 'validating' }
GtLWorkSessionSpec >> problemsFor: aContext [
	^ self allStrategies flatCollect: [ :each | each problemsFor: aContext ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> profileDigest [
	"The digest of the profile at creation, in the format of that time: it is only shown, never compared."

	^ profileDigest
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> profileDigest: aValue [
	profileDigest := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> profileName [
	^ profileName
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> profileName: aValue [
	profileName := aValue
]

{ #category : 'converting' }
GtLWorkSessionSpec >> readAgent: aDictionary types: theTypes [
	agentKind := theTypes
			strategyFrom: (aDictionary at: 'kind' ifAbsent: [ nil ])
			role: #agentKind.
	launchMode := theTypes
			strategyFrom: (aDictionary at: 'launchMode' ifAbsent: [ nil ])
			role: #launchMode.
	terminalApplication := theTypes
			strategyFrom: (aDictionary at: 'terminalApplication' ifAbsent: [ nil ])
			role: #terminalApplication.
	configurationParts := self
			strategiesAt: 'configurationParts'
			in: aDictionary
			role: #configurationPart
			types: theTypes.
	agentEnvironment := theTypes
			strategyFrom: (aDictionary at: 'environment' ifAbsent: [ nil ])
			role: #agentEnvironment.
	agentFolderPolicy := theTypes
			strategyFrom: (aDictionary at: 'folderPolicy' ifAbsent: [ nil ])
			role: #agentFolderPolicy.
	agentFolder := aDictionary at: 'folder' ifAbsent: [ nil ].
	mcpServers := (self
			strategiesAt: 'mcpServers'
			in: aDictionary
			role: #mcpServer
			types: theTypes) asArray.
	disabledMcpServices := (aDictionary at: 'disabledMcpServices' ifAbsent: [ #() ])
			asArray.
	unknownAgentKeys := GtLPersistedKeys
			unknownIn: aDictionary
			besides: self writtenAgentDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> readFrom: aDictionary [
	| aProfile theTypes |
	theTypes := GtLStrategyTypes new.
	aProfile := aDictionary at: 'profile' ifAbsent: [ Dictionary new ].
	profileName := aProfile at: 'name' ifAbsent: [ nil ].
	profileDigest := aProfile at: 'digest' ifAbsent: [ nil ].
	self
		readImage: (aDictionary at: 'image' ifAbsent: [ Dictionary new ])
		types: theTypes.
	self
		readAgent: (aDictionary at: 'agent' ifAbsent: [ Dictionary new ])
		types: theTypes.
	codeTransfer := theTypes
			strategyFrom: (aDictionary at: 'codeTransfer' ifAbsent: [ nil ])
			role: #codeTransfer.
	managerHooks := self
			strategiesAt: 'managerHooks'
			in: aDictionary
			role: #managerHook
			types: theTypes.
	managesSessions := aDictionary at: 'managesSessions' ifAbsent: [ false ].
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> readImage: aDictionary types: theTypes [
	imageSource := theTypes
			strategyFrom: (aDictionary at: 'source' ifAbsent: [ nil ])
			role: #imageSource.
	vmMode := (aDictionary at: 'vmMode' ifAbsent: [ #headless ]) asSymbol.
	initialWorlds := (aDictionary at: 'initialWorlds' ifAbsent: [ #none ]) asSymbol.
	saveOnStop := aDictionary at: 'saveOnStop' ifAbsent: [ true ].
	bootstrapPackages := (aDictionary at: 'bootstrapPackages' ifAbsent: [ #() ])
			asOrderedCollection.
	codeSync := theTypes
			strategyFrom: (aDictionary at: 'codeSync' ifAbsent: [ nil ])
			role: #codeSync.
	services := self
			strategiesAt: 'services'
			in: aDictionary
			role: #service
			types: theTypes.
	startupSteps := self
			strategiesAt: 'startupSteps'
			in: aDictionary
			role: #startupStep
			types: theTypes.
	controlChannelKind := theTypes
			strategyFrom: (aDictionary at: 'controlChannel' ifAbsent: [ nil ])
			role: #controlChannel.
	unknownImageKeys := GtLPersistedKeys
			unknownIn: aDictionary
			besides: self writtenImageDictionary
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> saveOnStop [
	"Stop image saves the image before it quits, so the session's own work is in it at the next start."

	^ saveOnStop ifNil: [ saveOnStop := true ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> saveOnStop: aBoolean [
	saveOnStop := aBoolean
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> serviceNamed: aName [
	^ self services detect: [ :each | each name = aName ] ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> services [
	^ services ifNil: [ services := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> services: aValue [
	services := aValue
]

{ #category : 'copying' }
GtLWorkSessionSpec >> snapshot [
	^ self class fromDictionary: self asDictionary
]

{ #category : 'validating' }
GtLWorkSessionSpec >> startsAnMcpService: aStep [
	^ self services
		anySatisfy: [ :each | each kind = #mcp and: [ aStep startsService: each name ] ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> startupSteps [
	^ startupSteps ifNil: [ startupSteps := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> startupSteps: aValue [
	startupSteps := aValue
]

{ #category : 'private' }
GtLWorkSessionSpec >> strategiesAt: aKey in: aDictionary role: aRole types: theTypes [
	^ (aDictionary at: aKey ifAbsent: [ #() ])
		collect: [ :each | theTypes strategyFrom: each role: aRole ]
		as: OrderedCollection
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> terminalApplication [
	^ terminalApplication
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> terminalApplication: aValue [
	terminalApplication := aValue
]

{ #category : 'validating' }
GtLWorkSessionSpec >> typeProblems [
	"The strategies whose class declares no type of its own (a client's subclass): they are written by their class name and read back only while that class is loaded under that name. The work session still runs; the client package should declare a type."

	| theProblems |
	theProblems := OrderedCollection new.
	(self allStrategies flatCollect: [ :each | each withAllSubStrategies ])
		do: [ :each | 
			each typeProblem
				ifNotNil: [ :aProblem | (theProblems includes: aProblem) ifFalse: [ theProblems add: aProblem ] ] ].
	^ theProblems asArray
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> unknownAgentKeys [
	^ unknownAgentKeys ifNil: [ unknownAgentKeys := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> unknownImageKeys [
	^ unknownImageKeys ifNil: [ unknownImageKeys := OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> unresolvedStrategies [
	"Transitive: an unresolved copy plan or pre-copy hook inside a resolved image source is a problem of the spec too."

	^ (self allStrategies flatCollect: [ :each | each withAllSubStrategies ])
		reject: [ :each | each isResolved ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> vmMode [
	^ vmMode ifNil: [ vmMode := #headless ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> vmMode: aValue [
	vmMode := aValue
]

{ #category : 'testing' }
GtLWorkSessionSpec >> writesBuiltInConfigurationInTheImage [
	"The session image writes the workbench's own configuration into the agent folder: a startup step of the built-in writer does it at every start. This step is the choice: nothing else says who writes."

	^ self startupSteps anySatisfy: [ :each | each writesBuiltInConfiguration ]
]

{ #category : 'converting' }
GtLWorkSessionSpec >> writtenAgentDictionary [
	"The MCP keys are written only when they are not empty."

	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'kind' put: (self dictionaryOf: agentKind);
			at: 'launchMode' put: (self dictionaryOf: launchMode);
			at: 'terminalApplication' put: (self dictionaryOf: terminalApplication);
			at: 'configurationParts' put: (self dictionariesOf: self configurationParts);
			at: 'environment' put: (self dictionaryOf: agentEnvironment);
			at: 'folderPolicy' put: (self dictionaryOf: agentFolderPolicy);
			at: 'folder' put: agentFolder;
			yourself.
	self mcpServers
		ifNotEmpty: [ aDictionary at: 'mcpServers' put: (self dictionariesOf: self mcpServers) ].
	self disabledMcpServices
		ifNotEmpty: [ :theNames | aDictionary at: 'disabledMcpServices' put: theNames asArray ].
	^ aDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> writtenDictionary [
	"The spec is grouped by process: image is what the session image reads and runs, agent what the manager starts. The MCP keys are written only when they are not empty."

	^ OrderedDictionary new
		at: 'profile'
			put: (OrderedDictionary new
					at: 'name' put: profileName;
					at: 'digest' put: profileDigest;
					yourself);
		at: 'image' put: self imageDictionary;
		at: 'agent' put: self agentDictionary;
		at: 'codeTransfer' put: (self dictionaryOf: codeTransfer);
		at: 'managerHooks' put: (self dictionariesOf: self managerHooks);
		at: 'managesSessions' put: self managesSessions;
		yourself
]

{ #category : 'converting' }
GtLWorkSessionSpec >> writtenImageDictionary [
	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'source' put: (self dictionaryOf: imageSource);
			at: 'vmMode' put: self vmMode;
			at: 'initialWorlds' put: self initialWorlds;
			at: 'saveOnStop' put: self saveOnStop;
			at: 'bootstrapPackages' put: self bootstrapPackages asArray;
			yourself.
	codeSync
		ifNotNil: [ aDictionary at: 'codeSync' put: codeSync asSpecDictionary ].
	^ aDictionary
		at: 'services' put: (self dictionariesOf: self services);
		at: 'startupSteps' put: (self dictionariesOf: self startupSteps);
		at: 'controlChannel' put: (self dictionaryOf: controlChannelKind);
		yourself
]
