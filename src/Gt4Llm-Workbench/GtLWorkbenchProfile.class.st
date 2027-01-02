"
I am a template for new work sessions: a name, a description and a spec whose strategies are prototypes.

A request starts from a snapshot of my template ({{gtMethod:GtLWorkbenchProfile>>#specIn:}}, which completes it from the workbench, such as its Claude folder), and the user edits that copy; I am never looked up again. A built-in profile is an agent and an image source ({{gtMethod:GtLWorkbenchProfile class>>#templateFrom:agent:}}), never where the agent runs: the agent runs where the workbench runs a new agent of its kind, the setting Preferred run mode when it can ({{gtMethod:GtLWorkbenchSettings>>#runModeFor:}}), and the request may change it; one on a GT release names no tag but follows the workbench setting GT release of new agent images ({{gtMethod:GtLReleaseImageSource class>>#followingTheSetting}}), so a new release changes no profile.

Profiles are class-side methods with `<gtLWorkbenchProfile: n>`, n ordering them ({{gtMethod:GtLWorkbenchProfile class>>#builtIns}}); a client package adds its own the same way, as class-side extension methods. The first that is quick to provision and has no problems is the workbench's quick start profile ({{gtMethod:GtLWorkbenchProfile>>#isForQuickStart}}), else the first: the New session form and launchWorkSession start from it ({{gtMethod:GtLWorkbench>>#quickStartProfile}}), and the workbench agent takes the first that can run it ({{gtMethod:GtLWorkbenchProfile>>#isForWorkbenchAgent}}).
"
Class {
	#name : 'GtLWorkbenchProfile',
	#superclass : 'Object',
	#instVars : [
		'name',
		'description',
		'template',
		'namingPolicy'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'templates' }
GtLWorkbenchProfile class >> addAgent: anAgentKind to: aSpec [
	"The agent of a built-in profile: anAgentKind, a new agent folder with the default instructions, HOME inherited. Where it runs is the request's (GtLWorkbenchProfile>>#specIn:); the terminal is left to the host, which opens its own at launch (GtLHost>>defaultTerminalApplication); the setup type is left to the request (GtLAgentKind>>completeIn:)."

	aSpec agent
		kind: anAgentKind;
		terminalApplication: nil;
		environment: self homeEnvironment;
		folderPolicy: GtLNewAgentFolderPolicy new.
	aSpec configurationParts
		add: (GtLInstructionsPart
				pageTitled: self defaultInstructionsPageTitle
				text: self defaultInstructions).
	^ aSpec
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> builtInSelectors [
	^ ((Pragma allNamed: #gtLWorkbenchProfile: in: self class)
		asSortedCollection: [ :a :b | (a argumentAt: 1) <= (b argumentAt: 1) ])
		asArray collect: [ :each | each methodSelector ]
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> builtIns [
	"Client packages add profiles as class-side extension methods with the same pragma; its argument orders them."

	^ ((Pragma allNamed: #gtLWorkbenchProfile: in: self class)
		asSortedCollection: [ :a :b | (a argumentAt: 1) <= (b argumentAt: 1) ])
		collect: [ :each | self perform: each methodSelector ]
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> claudeTemplateFrom: anImageSource [
	^ self templateFrom: anImageSource agent: GtLClaudeCodeAgentKind new
]

{ #category : 'templates' }
GtLWorkbenchProfile class >> codexTemplateFrom: anImageSource [
	^ self templateFrom: anImageSource agent: GtLCodexAgentKind new
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> copyOfInstallationWithClaude [
	<gtLWorkbenchProfile: 35>
	^ self
		name: 'Copy of an installation + Claude'
		description: 'Copies the saved files of an installation that is not running (APFS clone): its git repositories are copied, so the copy commits on its own; set the installation in the request.'
		template: (self claudeTemplateFrom: GtLCopyInstallationImageSource new)
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> defaultInstructions [
	^ '# Work session

You work with a Glamorous Toolkit image through its MCP server, which the workbench configured for your agent.
Run examples after every change and keep them green.

Follow [[Rules for Moldable Development for Glamorous Toolkit]] and [[Rules for styling replies]].'
]

{ #category : 'accessing' }
GtLWorkbenchProfile class >> defaultInstructionsPageTitle [
	"The page the built-in agent profiles take their instructions from; the New session form creates it from defaultInstructions."

	^ 'Agent Workbench session instructions'

]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> existingInstallationWithClaude [
	<gtLWorkbenchProfile: 40>
	| aTemplate |
	aTemplate := self claudeTemplateFrom: GtLExistingInstallationImageSource new.
	aTemplate agent folderPolicy: GtLExistingAgentFolderPolicy new.
	^ self
		name: 'Existing installation + Claude'
		description: 'Registers an installation and an agent folder that already exist (set both in the request); nothing is copied or deleted.'
		template: aTemplate
]

{ #category : 'environment' }
GtLWorkbenchProfile class >> homeEnvironment [
	"Only the name: the agent home is set at launch and never written. The Claude setup adds the names Claude Code needs."

	^ GtLAgentEnvironmentVariables new
		inherit: 'HOME';
		yourself
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> imageOnly [
	<gtLWorkbenchProfile: 60>
	| aSpec |
	aSpec := GtLWorkSessionSpec new.
	aSpec image source: GtLReleaseImageSource followingTheSetting.
	aSpec agent runMode: GtLNoAgentRunMode new.
	aSpec services add: GtLServiceSpec control.
	aSpec startupSteps
		add: (GtLStartPharoLinkAction service: 'control');
		add: GtLMarkWorldsStartupAction new.
	GtLWindowChoice gtWindow applyTo: aSpec image.
	^ self
		name: 'Image only'
		description: 'A GT image with a window and the control channel; no MCP server, no agent.'
		template: aSpec
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> imageTemplateFrom: anImageSource [
	| aSpec |
	aSpec := GtLWorkSessionSpec new.
	aSpec image source: anImageSource.
	aSpec services
		add: GtLServiceSpec mcp;
		add: GtLServiceSpec control.
	aSpec startupSteps
		add: GtLStopDuplicateServersAction new;
		add: (GtLStartMcpServerAction service: 'mcp');
		add: (GtLStartPharoLinkAction service: 'control');
		add: GtLMarkWorldsStartupAction new.
	^ aSpec
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> localBuildWithClaude [
	<gtLWorkbenchProfile: 5>
	^ self
		name: 'GT local build + Claude'
		description: 'A new local build of GT (gt-installer local-build: about 9 minutes, 1.7 GB) with its own git repositories, a GT window, its own MCP server and PharoLink, and Claude Code.'
		template: (self claudeTemplateFrom: GtLLocalBuildImageSource new)
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> localBuildWithCodex [
	<gtLWorkbenchProfile: 25>
	^ self
		name: 'GT local build + Codex'
		description: 'A new local build of GT (gt-installer local-build: about 9 minutes, 1.7 GB) with its own git repositories, a GT window, its own MCP server and PharoLink, and Codex.'
		template: (self codexTemplateFrom: GtLLocalBuildImageSource new)
]

{ #category : 'instance creation' }
GtLWorkbenchProfile class >> name: aName description: aDescription template: aSpec [
	^ self new
		setName: aName
		description: aDescription
		template: aSpec
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> releaseWithClaude [
	<gtLWorkbenchProfile: 10>
	^ self
		name: 'GT release + Claude'
		description: 'The GT release of the workbench setting (downloaded once, then taken from the cache) with a GT window, its own MCP server and PharoLink, and Claude Code.'
		template: (self claudeTemplateFrom: GtLReleaseImageSource followingTheSetting)
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> releaseWithCodex [
	<gtLWorkbenchProfile: 26>
	^ self
		name: 'GT release + Codex'
		description: 'The GT release of the workbench setting (downloaded once, then taken from the cache) with a GT window, its own MCP server and PharoLink, and Codex.'
		template: (self codexTemplateFrom: GtLReleaseImageSource followingTheSetting)
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> templateFrom: anImageSource agent: anAgentKind [
	"A built-in agent profile's template: the image of anImageSource with a GT window, and its agent."

	| aSpec |
	aSpec := self addAgent: anAgentKind to: (self imageTemplateFrom: anImageSource).
	GtLWindowChoice gtWindow applyTo: aSpec image.
	^ aSpec
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> worker [
	<gtLWorkbenchProfile: 50>
	^ self
		name: 'Worker image (no agent)'
		description: 'An image whose MCP server (named worker_<port>) is used by another agent, such as the workbench image''s.'
		template: (self workerTemplateFrom: GtLReleaseImageSource followingTheSetting)
]

{ #category : 'templates' }
GtLWorkbenchProfile class >> workerTemplateFrom: anImageSource [
	| aSpec |
	aSpec := self imageTemplateFrom: anImageSource.
	(aSpec serviceNamed: 'mcp') option: 'serverName' put: 'worker_<port>'.
	aSpec agent runMode: GtLNoAgentRunMode new.
	^ aSpec
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> description [
	^ description
]

{ #category : 'printing' }
GtLWorkbenchProfile >> descriptionText [
	^ name , String cr , String cr , description
		, (template agentKind
				ifNil: [ '' ]
				ifNotNil: [ :anAgentKind | String cr , String cr , 'Agent: ' , anAgentKind summaryText ])
]

{ #category : 'views' }
GtLWorkbenchProfile >> gtDescriptionFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Description';
		priority: 1;
		question: 'What does a work session made from this profile get?';
		text: [ self descriptionText ]
]

{ #category : 'gt-extensions' }
GtLWorkbenchProfile >> gtTemplateFor: aView [
	<gtView>
	^ aView forward
		title: 'Strategies';
		priority: 10;
		question: 'Which strategies does a work session made from this profile use?';
		object: [ template ];
		view: #gtStrategiesFor:
]

{ #category : 'testing' }
GtLWorkbenchProfile >> hasAgent [
	^ template agentKind notNil
]

{ #category : 'testing' }
GtLWorkbenchProfile >> isForQuickStart [
	"The Start card's prompt starts at once: no image that takes minutes to provision, no choice to make."

	^ template imageSource isQuickToProvision
		and: [ (template problemsFor: nil) isEmpty ]
]

{ #category : 'testing' }
GtLWorkbenchProfile >> isForWorkbenchAgent [
	"The workbench agent runs in a terminal, from a wrapper script (GtLWorkbenchAgent>>#spec), whatever the Preferred run mode."

	^ template agentKind notNil and: [ template agentKind canRunTheWorkbenchAgent ]
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> name [
	^ name
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> namingPolicy [
	^ namingPolicy ifNil: [ GtLWorkSessionNamingPolicy new ]
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> namingPolicy: aNamingPolicy [
	namingPolicy := aNamingPolicy
]

{ #category : 'printing' }
GtLWorkbenchProfile >> printOn: aStream [
	aStream
		nextPutAll: 'Profile ';
		nextPutAll: name
]

{ #category : 'initialization' }
GtLWorkbenchProfile >> setName: aName description: aDescription template: aSpec [
	name := aName.
	description := aDescription.
	template := aSpec
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> specIn: aWorkbench [
	"A snapshot of my template whose strategies took what they lack from aWorkbench, such as its Claude folder or its Bedrock settings. I name no run mode: the agent runs where the workbench runs a new agent of its kind (GtLWorkbenchSettings>>#runModeFor:), and the request may change it. A template whose agent gets a new folder of its own gets the Default shared agent folder instead when that setting names one (takesTheDefaultAgentFolderIn:); the request keeps it only while it fits (GtLWorkSessionRequest>>#fitTheDefaultAgentFolder)."

	| aSpec |
	aSpec := self template snapshot.
	aSpec agentKind
		ifNotNil: [ :aKind | 
			aKind completeIn: aWorkbench environment: aSpec agentEnvironment.
			aSpec agent runMode: (aWorkbench settings runModeFor: aKind).
			(self takesTheDefaultAgentFolderIn: aWorkbench)
				ifTrue: [ aSpec agent folderPolicy: aWorkbench defaultSharedAgentFolderPolicy ] ].
	^ aSpec
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> takesTheDefaultAgentFolderIn: aWorkbench [
	"Whether a request from me starts with the setting Default shared agent folder: my template's agent gets a new folder of its own, and the setting names a folder."

	| aSpec |
	aSpec := self template.
	^ aSpec agentKind notNil
		and: [ (aSpec agentFolderPolicy isNil or: [ aSpec agentFolderPolicy isDefault ])
				and: [ aWorkbench defaultSharedAgentFolderPolicy notNil ] ]
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> template [
	^ template
]
