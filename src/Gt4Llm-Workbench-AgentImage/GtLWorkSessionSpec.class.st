"
I am the spec of one work session: what its agent image and its agent are made of, as typed strategies.

I am a snapshot. The workbench image makes me from a profile and the user's choices when it creates the work session, writes me into session.json ({{gtClass:GtLWorkSessionDescriptor}}) and reads me back from there, in the workbench image and in the agent image; I am never rebuilt from the profile. I am grouped by the process that uses each part:
- image, what the agent image reads and runs: the image source, the code policy ({{gtClass:GtLCodePolicy}}), the services ({{gtClass:GtLServiceSpec}}), the startup steps ({{gtClass:GtLStartupAction}}), the control channel and the client packages
- agent, what the workbench image starts: the agent kind, how it is launched, the terminal, the configuration parts, the environment, the agent folder, the MCP servers the image does not serve and the image's MCP services the agents do not get
- the lifecycle hooks, which the workbench image runs

Every strategy is persisted as its role, type and parameters ({{gtClass:GtLTypedRecord}}), never as a class name unless its class declares no type ({{gtMethod:GtLWorkSessionSpec>>#typeProblems}}). A strategy that no loaded class reads, as the agent-side strategies in an agent image, stays as it was read ({{gtClass:GtLUnresolvedRecord}}) and is written back unchanged, and so are the keys I do not know.

{{gtMethod:GtLWorkSessionSpec>>#bootstrapPackages}} derives the packages a fresh agent image loads: the agent-image packages of the workbench's baseline ({{gtClass:GtLWorkbenchPackages}}), the client packages, and the package of every image-side strategy, so a client's startup step brings its own package. {{gtMethod:GtLWorkSessionSpec>>#imageSideStrategyProblems}} and {{gtMethod:GtLWorkSessionSpec>>#agentConfigurationProblems}} say why such steps cannot run as they stand.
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
		'lifecycleHooks',
		'agentKind',
		'launchMode',
		'terminalApplication',
		'controlChannelKind',
		'configurationParts',
		'agentEnvironment',
		'agentFolderPolicy',
		'agentFolder',
		'vmMode',
		'initialWorlds',
		'managesSessions',
		'profileName',
		'profileDigest',
		'mcpServers',
		'disabledMcpServices',
		'unknownImageKeys',
		'unknownAgentKeys',
		'codePolicy',
		'clientPackages'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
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
GtLWorkSessionSpec class >> hookRoles [
	"The roles of the lifecycle hooks and of the copy source's pre-copy hooks: a record of these roles that does not read back is a problem of the work session's row, not of its descriptor."

	^ #(#lifecycleHook #preCopyHook)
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
	"Why the steps that write the agent folder cannot run as they stand: one before a step that starts an MCP service of the image (its entries would not name the port that service binds), a writer whose code the agent image does not get, two steps with writers of one type (they would share one record of the folder). A step alone says its own problems (problemsFor:)."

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
										add: 'the agent image does not get the code of ' , aStep writer label
												, ' (package ' , aStep writer class package name , ')' ].
							theTypes add: aStep writer class jsonType ] ] ].
	theTypes asSet
		do: [ :aType | 
			(theTypes occurrencesOf: aType) > 1
				ifTrue: [ theProblems
						add: 'two steps write the agent configuration with a writer of type ' , aType
								, ': the agent image keeps one record of the folder per work session and writer type' ] ].
	^ theProblems asArray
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
				codePolicy};
		addAll: self services;
		addAll: self startupSteps;
		addAll: self lifecycleHooks;
		addAll: {agentKind.
				launchMode.
				terminalApplication.
				controlChannelKind};
		addAll: self configurationParts;
		addAll: {agentEnvironment.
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
	"The packages a fresh agent image loads, derived each time: the agent-image packages of the workbench's baseline (GtLWorkbenchPackages), the client packages the spec names (keptClientPackages), and the package of every image-side strategy that is not a workbench package (imageSideStrategyProblems names one that is). So a client step cannot be lost, nor pull the workbench into an agent image, and a spec read back gets the agent-image packages of the workbench image that starts it."

	| theNames |
	theNames := self workbenchPackages agentImagePackageNames asOrderedCollection.
	self keptClientPackages
		, (self imageSideStrategies collect: [ :each | each class package name asString ])
				asArray
		do: [ :aName | 
			((theNames includes: aName)
				or: [ self isWorkbenchPackageAgentImagesDoNotLoad: aName ])
				ifFalse: [ theNames add: aName ] ].
	^ theNames
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> chosenCodePolicy [
	"The code policy the spec says, or nil: a profile template that leaves it to the image source (GtLWorkSessionRequest>>codePolicy)."

	^ codePolicy
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> clientPackages [
	"The client packages the spec names, which a fresh agent image loads after the agent-image packages (bootstrapPackages). session.json keeps them under clientPackages, less any workbench package (keptClientPackages)."

	^ clientPackages ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> clientPackages: aCollection [
	clientPackages := aCollection
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> codePolicy [
	"How the workbench code reaches the agent image; a spec that names none takes the workbench image's code."

	^ codePolicy ifNil: [ GtLWorkbenchImageCodePolicy new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> codePolicy: aCodePolicy [
	codePolicy := aCodePolicy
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

{ #category : 'private' }
GtLWorkSessionSpec >> dictionariesOf: aCollection [
	^ (aCollection collect: [ :each | each asSpecDictionary ]) asArray
]

{ #category : 'private' }
GtLWorkSessionSpec >> dictionaryOf: aStrategy [
	^ aStrategy ifNotNil: [ aStrategy asSpecDictionary ]
]

{ #category : 'converting' }
GtLWorkSessionSpec >> dictionaryWithImage: anImageDictionary [
	"The spec is grouped by process: image is what the agent image reads and runs, agent what the workbench image starts. The MCP keys are written only when they are not empty."

	^ OrderedDictionary new
		at: 'profile'
			put: (OrderedDictionary new
					at: 'name' put: profileName;
					at: 'digest' put: profileDigest;
					yourself);
		at: 'image' put: anImageDictionary;
		at: 'agent' put: self agentDictionary;
		at: 'lifecycleHooks' put: (self dictionariesOf: self lifecycleHooks);
		at: 'managesSessions' put: self managesSessions;
		yourself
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
		items: [ self allStrategies flatCollect: [ :each | each withAllSubRecords ] ];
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

{ #category : 'converting' }
GtLWorkSessionSpec >> imageDictionary [
	^ GtLPersistedKeys add: self unknownImageKeys to: self writtenImageDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> imageDictionaryWithClientPackages: theNames [
	| aDictionary |
	aDictionary := OrderedDictionary new
			at: 'source' put: (self dictionaryOf: imageSource);
			at: 'vmMode' put: self vmMode;
			at: 'initialWorlds' put: self initialWorlds;
			at: 'clientPackages' put: theNames;
			yourself.
	codePolicy
		ifNotNil: [ aDictionary at: 'codePolicy' put: codePolicy asSpecDictionary ].
	^ aDictionary
		at: 'services' put: (self dictionariesOf: self services);
		at: 'startupSteps' put: (self dictionariesOf: self startupSteps);
		at: 'controlChannel' put: (self dictionaryOf: controlChannelKind);
		yourself
]

{ #category : 'validating' }
GtLWorkSessionSpec >> imageGetsCodeOfPackageNamed: aPackageName [
	"Whether the agent image runs with the code of the package: the startup script loads every bootstrap package, or, when the image keeps its workbench code, the bootstrap packages the image lacks."

	^ self bootstrapPackages includes: aPackageName
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> imageSideStrategies [
	"The strategies the agent image runs itself, with those they hold (the writer of a step); an unresolved one is a problem of the spec already."

	^ (self startupSteps select: [ :each | each isResolved ])
		flatCollect: [ :each | each withAllSubRecords select: [ :aStrategy | aStrategy isResolved ] ]
]

{ #category : 'validating' }
GtLWorkSessionSpec >> imageSideStrategyProblems [
	"An image-side strategy whose class is in a workbench package that agent images do not load (Gt4Llm-Workbench, say) would be lost in the agent image or pull the workbench into it: it is a problem of the spec, not a bootstrap package."

	self workbenchPackages hasBaseline ifFalse: [ ^ #() ].
	^ (self imageSideStrategies
		select: [ :each | self isWorkbenchPackageAgentImagesDoNotLoad: each class package name asString ])
		collect: [ :each | 
			each class name , ' is in ' , each class package name
				, ', which agent images do not load: a client step belongs in a package of its own' ]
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

{ #category : 'testing' }
GtLWorkSessionSpec >> isWorkbenchPackageAgentImagesDoNotLoad: aPackageName [
	^ self workbenchPackages hasBaseline
		and: [ (self workbenchPackages workbenchPackageNames includes: aPackageName)
				and: [ (self workbenchPackages agentImagePackageNames includes: aPackageName) not ] ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> jsonString [
	^ GtLAtomicFile jsonStringOf: self asDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> keepUnknownKeysOf: aDictionary [
	"As the trait's, besides my dictionary with the client packages as read: a read needs no baseline (keptClientPackages)."

	unknownKeys := GtLPersistedKeys
			unknownIn: aDictionary
			besides: self knownDictionary
			except: self keysReadButNotWritten
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> keptClientPackages [
	"The client packages less the workbench's own: an agent image gets those as agent-image packages or as the package of an image-side strategy, so a spec that named one would keep bootstrapping it after the workbench stops needing it. An image without the workbench's baseline, as an agent image that loaded only the agent-image packages, keeps them as read."

	self workbenchPackages hasBaseline ifFalse: [ ^ self clientPackages asArray ].
	^ (self clientPackages
		reject: [ :each | self workbenchPackages workbenchPackageNames includes: each ])
		asArray
]

{ #category : 'converting' }
GtLWorkSessionSpec >> knownDictionary [
	"My dictionary as written, with the client packages as read: a read needs no baseline (keptClientPackages)."

	^ self dictionaryWithImage: self knownImageDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> knownImageDictionary [
	"My image dictionary as written, with the client packages as read: a read needs no baseline (keptClientPackages)."

	^ self imageDictionaryWithClientPackages: self clientPackages asArray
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
GtLWorkSessionSpec >> lifecycleHooks [
	^ lifecycleHooks ifNil: [ lifecycleHooks := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> lifecycleHooks: aValue [
	lifecycleHooks := aValue
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> managesSessions [
	^ managesSessions ifNil: [ managesSessions := false ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> mcpServers [
	"The MCP servers that the agent image does not serve, as strategies: in the agent image they stay unresolved, since nothing there uses them."

	^ mcpServers ifNil: [ #() ]
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> mcpServers: aCollection [
	mcpServers := aCollection asArray
]

{ #category : 'accessing' }
GtLWorkSessionSpec >> preCopyHooks [
	"The pre-copy hooks of my image source: a copy source has them, the other sources none, and an image source that does not read back has none."

	(imageSource isNil or: [ imageSource isResolved not ]) ifTrue: [ ^ #() ].
	^ imageSource preCopyHooks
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
			recordFrom: (aDictionary at: 'kind' ifAbsent: [ nil ])
			role: #agentKind.
	launchMode := theTypes
			recordFrom: (aDictionary at: 'launchMode' ifAbsent: [ nil ])
			role: #launchMode.
	terminalApplication := theTypes
			recordFrom: (aDictionary at: 'terminalApplication' ifAbsent: [ nil ])
			role: #terminalApplication.
	configurationParts := self
			strategiesAt: 'configurationParts'
			in: aDictionary
			role: #configurationPart
			types: theTypes.
	agentEnvironment := theTypes
			recordFrom: (aDictionary at: 'environment' ifAbsent: [ nil ])
			role: #agentEnvironment.
	agentFolderPolicy := theTypes
			recordFrom: (aDictionary at: 'folderPolicy' ifAbsent: [ nil ])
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
	theTypes := GtLRecordTypes new.
	aProfile := aDictionary at: 'profile' ifAbsent: [ Dictionary new ].
	profileName := aProfile at: 'name' ifAbsent: [ nil ].
	profileDigest := aProfile at: 'digest' ifAbsent: [ nil ].
	self
		readImage: (aDictionary at: 'image' ifAbsent: [ Dictionary new ])
		types: theTypes.
	self
		readAgent: (aDictionary at: 'agent' ifAbsent: [ Dictionary new ])
		types: theTypes.
	lifecycleHooks := self
			strategiesAt: 'lifecycleHooks'
			in: aDictionary
			role: #lifecycleHook
			types: theTypes.
	managesSessions := aDictionary at: 'managesSessions' ifAbsent: [ false ].
	self keepUnknownKeysOf: aDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> readImage: aDictionary types: theTypes [
	imageSource := theTypes
			recordFrom: (aDictionary at: 'source' ifAbsent: [ nil ])
			role: #imageSource.
	vmMode := (aDictionary at: 'vmMode' ifAbsent: [ #headless ]) asSymbol.
	initialWorlds := (aDictionary at: 'initialWorlds' ifAbsent: [ #none ]) asSymbol.
	clientPackages := (aDictionary at: 'clientPackages' ifAbsent: [ #() ])
			asOrderedCollection.
	codePolicy := theTypes
			recordFrom: (aDictionary at: 'codePolicy' ifAbsent: [ nil ])
			role: #codePolicy.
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
			recordFrom: (aDictionary at: 'controlChannel' ifAbsent: [ nil ])
			role: #controlChannel.
	unknownImageKeys := GtLPersistedKeys
			unknownIn: aDictionary
			besides: self knownImageDictionary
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
		collect: [ :each | theTypes recordFrom: each role: aRole ]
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
	(self allStrategies flatCollect: [ :each | each withAllSubRecords ])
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

	^ (self allStrategies flatCollect: [ :each | each withAllSubRecords ])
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

{ #category : 'accessing' }
GtLWorkSessionSpec >> workbenchPackages [
	^ GtLWorkbenchPackages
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
	^ self dictionaryWithImage: self imageDictionary
]

{ #category : 'converting' }
GtLWorkSessionSpec >> writtenImageDictionary [
	^ self imageDictionaryWithClientPackages: self keptClientPackages
]
