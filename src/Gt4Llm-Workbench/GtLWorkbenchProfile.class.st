"
I am a template for new work sessions: a name, a description and a spec whose strategies are prototypes.

A request starts from a snapshot of my template ({{gtMethod:GtLWorkbenchProfile>>#specIn:}}, which completes it from the workbench, such as its Claude folder), and the user edits that copy; I am never looked up again. A built-in profile is an agent, a run mode and an image source ({{gtMethod:GtLWorkbenchProfile class>>#templateFrom:agent:runMode:}}); one on a GT release follows the latest release its workbench knows ({{gtClass:GtLLatestReleaseProfile}}).

Profiles are class-side methods with `<gtLWorkbenchProfile: n>`, n ordering them ({{gtMethod:GtLWorkbenchProfile class>>#builtIns}}); a client package adds its own the same way, as class-side extension methods. A workbench offers what each answers to {{gtMethod:GtLWorkbenchProfile>>#forWorkbench:}}. The first that is quick to provision and has no problems is the workbench's quick start profile ({{gtMethod:GtLWorkbenchProfile>>#isForQuickStart}}), else the first: the New session form and launchWorkSession start from it ({{gtMethod:GtLWorkbench>>#quickStartProfile}}), and the workbench agent takes the first that can run it ({{gtMethod:GtLWorkbenchProfile>>#isForWorkbenchAgent}}).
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
GtLWorkbenchProfile class >> addAgent: anAgentKind runMode: aRunMode to: aSpec [
	"The agent of a built-in profile: anAgentKind in aRunMode, a new agent folder with the default instructions, HOME inherited. The terminal is left to the host, which opens its own at launch (GtLHost>>defaultTerminalApplication); the setup type is left to the request (GtLAgentKind>>completeIn:)."

	aSpec agent
		kind: anAgentKind;
		runMode: aRunMode;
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
GtLWorkbenchProfile class >> claudeInTerminalTemplateFrom: anImageSource [
	^ self
		templateFrom: anImageSource
		agent: GtLClaudeCodeAgentKind new
		runMode: GtLTerminalRunMode new
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> claudeThroughAcpTemplateFrom: anImageSource [
	^ self
		templateFrom: anImageSource
		agent: GtLClaudeCodeAgentKind new
		runMode: GtLAcpRunMode new
]

{ #category : 'templates' }
GtLWorkbenchProfile class >> codexInTerminalTemplateFrom: anImageSource [
	^ self
		templateFrom: anImageSource
		agent: GtLCodexAgentKind new
		runMode: GtLTerminalRunMode new
]

{ #category : 'templates' }
GtLWorkbenchProfile class >> codexThroughAcpTemplateFrom: anImageSource [
	^ self
		templateFrom: anImageSource
		agent: GtLCodexAgentKind new
		runMode: GtLAcpRunMode new
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> copyOfInstallationWithClaudeInTerminal [
	<gtLWorkbenchProfile: 35>
	^ self
		name: 'Copy of an installation + Claude in Terminal'
		description: 'Copies the saved files of an installation that is not running (APFS clone): its git repositories are copied, so the copy commits on its own; set the installation in the request.'
		template: (self
				claudeInTerminalTemplateFrom: GtLCopyInstallationImageSource new)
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
GtLWorkbenchProfile class >> defaultReleaseTag [
	"The GT release of the running image, nil when it is unknown: what a template names while no workbench is at hand. A profile that is to follow the latest release a workbench knows is a GtLLatestReleaseProfile."

	^ GtLWorkbenchImageGtBase currentVersionTag
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> existingInstallationWithClaudeInTerminal [
	<gtLWorkbenchProfile: 40>
	| aTemplate |
	aTemplate := self
			claudeInTerminalTemplateFrom: GtLExistingInstallationImageSource new.
	aTemplate agent folderPolicy: GtLExistingAgentFolderPolicy new.
	^ self
		name: 'Existing installation + Claude in Terminal'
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
	aSpec image source: (GtLReleaseImageSource tag: self defaultReleaseTag).
	aSpec agent runMode: GtLNoAgentRunMode new.
	aSpec services add: GtLServiceSpec control.
	aSpec startupSteps
		add: (GtLStartPharoLinkAction service: 'control');
		add: GtLMarkWorldsStartupAction new.
	GtLWindowChoice gtWindow applyTo: aSpec image.
	^ GtLLatestReleaseProfile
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
GtLWorkbenchProfile class >> localBuildWithClaudeInTerminal [
	<gtLWorkbenchProfile: 5>
	^ self
		name: 'GT local build + Claude in Terminal'
		description: 'A new local build of GT (gt-installer local-build: about 9 minutes, 1.7 GB) with its own git repositories, its own MCP server and PharoLink, Claude Code in a Terminal.app window.'
		template: (self claudeInTerminalTemplateFrom: GtLLocalBuildImageSource new)
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> localBuildWithClaudeThroughAcp [
	<gtLWorkbenchProfile: 20>
	^ self
		name: 'GT local build + Claude through ACP'
		description: 'A new local build of GT (gt-installer local-build: about 9 minutes, 1.7 GB) with its own git repositories and a GT window; Claude Code runs through ACP inside the agent image, in an ACP tab of its world (no Terminal window).'
		template: (self claudeThroughAcpTemplateFrom: GtLLocalBuildImageSource new)
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> localBuildWithCodexInTerminal [
	<gtLWorkbenchProfile: 25>
	^ self
		name: 'GT local build + Codex in Terminal'
		description: 'A new local build of GT (gt-installer local-build: about 9 minutes, 1.7 GB) with its own git repositories, its own MCP server and PharoLink, Codex in a Terminal.app window.'
		template: (self codexInTerminalTemplateFrom: GtLLocalBuildImageSource new)
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> localBuildWithCodexThroughAcp [
	<gtLWorkbenchProfile: 28>
	^ self
		name: 'GT local build + Codex through ACP'
		description: 'A new local build of GT (gt-installer local-build: about 9 minutes, 1.7 GB) with its own git repositories and a GT window; Codex runs through ACP inside the agent image, in an ACP tab of its world (no Terminal window).'
		template: (self codexThroughAcpTemplateFrom: GtLLocalBuildImageSource new)
]

{ #category : 'instance creation' }
GtLWorkbenchProfile class >> name: aName description: aDescription template: aSpec [
	^ self new
		setName: aName
		description: aDescription
		template: aSpec
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> releaseWithClaudeInTerminal [
	<gtLWorkbenchProfile: 10>
	^ GtLLatestReleaseProfile
		name: 'GT release + Claude in Terminal'
		description: 'A cached GT release (fast), its own MCP server and PharoLink, Claude Code in a Terminal.app window.'
		template: (self
				claudeInTerminalTemplateFrom: (GtLReleaseImageSource tag: self defaultReleaseTag))
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> releaseWithClaudeThroughAcp [
	<gtLWorkbenchProfile: 15>
	^ GtLLatestReleaseProfile
		name: 'GT release + Claude through ACP'
		description: 'A cached GT release with a GT window; Claude Code runs through ACP inside the agent image, in an ACP tab of its world (no Terminal window).'
		template: (self
				claudeThroughAcpTemplateFrom: (GtLReleaseImageSource tag: self defaultReleaseTag))
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> releaseWithCodexInTerminal [
	<gtLWorkbenchProfile: 26>
	^ GtLLatestReleaseProfile
		name: 'GT release + Codex in Terminal'
		description: 'A cached GT release (fast), its own MCP server and PharoLink, Codex in a Terminal.app window.'
		template: (self
				codexInTerminalTemplateFrom: (GtLReleaseImageSource tag: self defaultReleaseTag))
]

{ #category : 'built-in profiles' }
GtLWorkbenchProfile class >> releaseWithCodexThroughAcp [
	<gtLWorkbenchProfile: 27>
	^ GtLLatestReleaseProfile
		name: 'GT release + Codex through ACP'
		description: 'A cached GT release with a GT window; Codex runs through ACP inside the agent image, in an ACP tab of its world (no Terminal window).'
		template: (self
				codexThroughAcpTemplateFrom: (GtLReleaseImageSource tag: self defaultReleaseTag))
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> templateFrom: anImageSource agent: anAgentKind runMode: aRunMode [
	"A built-in agent profile's template: the image of anImageSource with a GT window, and its agent."

	| aSpec |
	aSpec := self
			addAgent: anAgentKind
			runMode: aRunMode
			to: (self imageTemplateFrom: anImageSource).
	GtLWindowChoice gtWindow applyTo: aSpec image.
	^ aSpec
]

{ #category : 'built-ins' }
GtLWorkbenchProfile class >> worker [
	<gtLWorkbenchProfile: 50>
	^ GtLLatestReleaseProfile
		name: 'Worker image (no agent)'
		description: 'An image whose MCP server (named worker_<port>) is used by another agent, such as the workbench image''s.'
		template: (self
				workerTemplateFrom: (GtLReleaseImageSource tag: self defaultReleaseTag))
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

{ #category : 'accessing' }
GtLWorkbenchProfile >> digest [
	^ GtLCanonicalJson digestOfText: template jsonString
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> forWorkbench: aWorkbench [
	"The profile aWorkbench offers for me: myself. A profile whose template depends on the workbench answers a copy for it and stays as it is (GtLLatestReleaseProfile)."

	^ self
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> giveReleaseTo: aSpec [
	"aSpec, made from an earlier version of me, gets the release my template names; nothing to give unless I follow the latest one (GtLLatestReleaseProfile)."

	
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
	^ template agentKind notNil and: [ template runModeOrNoAgent hasAgent ]
]

{ #category : 'testing' }
GtLWorkbenchProfile >> isForQuickStart [
	"The Start card's prompt starts at once: no image that takes minutes to provision, no choice to make."

	^ template imageSource isQuickToProvision
		and: [ (template problemsFor: nil) isEmpty ]
]

{ #category : 'testing' }
GtLWorkbenchProfile >> isForWorkbenchAgent [
	^ template agentKind notNil
		and: [ template runModeOrNoAgent startsTheAgentFromAWrapperScript
				and: [ template agentKind canRunTheWorkbenchAgent ] ]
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
	"A snapshot of my template whose strategies took what they lack from aWorkbench, such as its Claude folder or its Bedrock settings."

	| aSpec |
	aSpec := self template snapshot.
	aSpec agentKind
		ifNotNil: [ :aKind | aKind completeIn: aWorkbench environment: aSpec agentEnvironment ].
	^ aSpec
]

{ #category : 'accessing' }
GtLWorkbenchProfile >> template [
	^ template
]
