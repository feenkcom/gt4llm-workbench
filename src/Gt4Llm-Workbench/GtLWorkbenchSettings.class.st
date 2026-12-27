"
I am the settings of a workbench, kept in `settings.json` under its root, so that its ports, timeouts and policies are the user's choice rather than constants.

They are, by group:
- ports: the port range of each kind of service and the workbench tools' port;
- times: the timeouts, the monitor's periods (by default a transcript read every 2 s and a probe every 5 s) and the priority of background work;
- images: the limit of running images (6 by default), the quit policy (leave the work sessions running by default, or stop them at every quit or at the next one only) and the first GT release that carries the workbench code;
- agents: the agent home and the Claude folder new requests start from, the workbench agent, the setup types offered per agent kind, the Codex hooks and the Bedrock settings;
- logs: whether the workbench writes Beacon log files.

{{gtMethod:GtLWorkbenchSettings class>>#all}} lists every setting once, each a {{gtClass:GtLWorkbenchSetting}} with its label, description and type; the Settings view of the workbench edits them, and the change of one is an operation of the workbench ({{gtMethod:GtLWorkbench>>#change:to:}}).

A value of the file that its type refuses leaves that setting at its default, and the Settings view says why ({{gtMethod:GtLWorkbenchSettings>>#refusedValueOf:}}). A file that cannot be read gives the default settings ({{gtMethod:GtLWorkbench>>#readSettings}}); neither such a file nor one a newer workbench wrote is ever written over ({{gtMethod:GtLWorkbenchSettings>>#readProblem}}). Keys this workbench does not know are kept as they are.
"
Class {
	#name : 'GtLWorkbenchSettings',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'mcpPortRange',
		'controlPortRange',
		'otherPortRange',
		'imageStartTimeout',
		'agentLaunchTimeout',
		'channelTimeout',
		'monitorPeriod',
		'transcriptPeriod',
		'maxRunningImages',
		'stopWorkSessionsOnQuit',
		'stopAllAtNextQuit',
		'stopTimeout',
		'terminateTimeout',
		'stopAllTimeout',
		'probeTimeout',
		'transcriptChunksPerTick',
		'backgroundPriority',
		'adapterInstallTimeout',
		'workbenchToolsPort',
		'saveTimeout',
		'workbenchAgentFolder',
		'agentHome',
		'unresponsiveAfter',
		'heartbeatPeriod',
		'bedrockSetup',
		'formatReading',
		'refusedValues',
		'firstReleaseWithWorkbench',
		'workbenchAgentSkillPages',
		'codexBypassesHookTrust',
		'codexWritesHooks',
		'claudeFolder',
		'setupTypes',
		'endHookTimeout',
		'writesBeaconLogs',
		'unreadableProblem'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchSettings class >> all [
	"Every setting of settings.json, in the order the editor shows them: persistence, the known keys and the editor read this list."

	| aDuration anInteger aBoolean aPath aRange |
	aDuration := GtLDurationSettingType new.
	anInteger := GtLIntegerSettingType new.
	aBoolean := GtLBooleanSettingType new.
	aPath := GtLPathSettingType new.
	aRange := GtLPortRangeSettingType new.
	^ {GtLMcpPortRangeSetting
			key: #mcpPortRange
			label: 'MCP ports of the sessions'
			type: aRange
			description: 'The ports the workbench chooses from, first and last included, for the MCP servers of a work session whose port the request leaves empty. Its last port is the proposed port of the workbench tools, so a range of one port needs the workbench tools'' port set outside it.'.
		GtLWorkbenchSetting
			key: #controlPortRange
			label: 'Control ports of the sessions'
			type: aRange
			description: 'The ports the workbench chooses from, first and last included, for the control channel (PharoLink) of a work session.'.
		GtLWorkbenchSetting
			key: #otherPortRange
			label: 'Other ports of the sessions'
			type: aRange
			description: 'The ports the workbench chooses from, first and last included, for every other service of a work session, such as a daemon that a client hook starts.'.
		GtLWorkbenchSetting
			key: #agentHome
			label: 'Agent HOME'
			type: aPath
			description: 'The HOME of the agents the workbench starts, unless their profile sets HOME itself. Empty: the home of the account the image runs as, never the HOME variable of the workbench image.'.
		(GtLWorkbenchSetting
			key: #claudeFolder
			label: 'Claude folder'
			type: GtLHomePathSettingType new
			description: 'The Claude folder (CLAUDE_CONFIG_DIR) that new requests for Claude Code and the workbench agent start from: its login, settings, skills and the conversations the New session form offers to continue. Empty or ~/.claude is Claude''s default in the agent home (~); a request can choose another folder, and a change reaches the next new request.')
			referencePage: 'Agent Workbench: agents (reference)'.
		GtLWorkbenchSetting
			key: #maxRunningImages
			label: 'Running images at most'
			type: anInteger
			description: 'How many agent images may run or start at the same time. Running images and the operations that start one both count; while the limit is reached, Create and Start are refused with the reason.'.
		GtLWorkbenchSetting
			key: #imageStartTimeout
			label: 'Image start timeout (s)'
			type: aDuration
			description: 'How long Create and Start wait for an agent image to report that it is ready, before they fail.'.
		GtLWorkbenchSetting
			key: #agentLaunchTimeout
			label: 'Agent launch timeout (s)'
			type: aDuration
			description: 'How long the workbench waits for a started agent, in Terminal or through ACP, to report that it runs, before the launch fails.'.
		GtLWorkbenchSetting
			key: #adapterInstallTimeout
			label: 'ACP adapter install timeout (s)'
			type: aDuration
			description: 'How long the install of the ACP adapter may take. A first install downloads about 460 MB.'.
		GtLWorkbenchSetting
			key: #channelTimeout
			label: 'Control channel timeout (s)'
			type: aDuration
			description: 'How long one call through the control channel to an agent image may take, before it counts as timed out.'.
		GtLWorkbenchSetting
			key: #probeTimeout
			label: 'Probe timeout (s)'
			type: aDuration
			description: 'How long the monitor waits for the probe of one work session, before it goes on with the others.'.
		GtLWorkbenchSetting
			key: #unresponsiveAfter
			label: 'Not responding after (s)'
			type: aDuration
			description: 'How long the processes of an agent image may not run, as the pulse of its watchdog says, before its work session is Unresponsive, with Stop image (which cannot save then), Stop without saving and Kill offered at once.'.
		GtLWorkbenchSetting
			key: #heartbeatPeriod
			label: 'Heartbeat period of the images (s)'
			type: aDuration
			description: 'How often an agent image rewrites its status file with a new heartbeat time. An image takes the period at its next start.'.
		GtLWorkbenchSetting
			key: #stopTimeout
			label: 'Stop timeout (s)'
			type: aDuration
			description: 'How long a stop waits for the agent image to end after it was asked to quit, before it sends TERM and then KILL.'.
		GtLWorkbenchSetting
			key: #saveTimeout
			label: 'Save timeout (s)'
			type: aDuration
			description: 'How long Stop waits for an agent image to save itself and quit. By default as long as the image start timeout: saving an image takes about as long as starting it.'.
		GtLWorkbenchSetting
			key: #terminateTimeout
			label: 'Terminate timeout (s)'
			type: aDuration
			description: 'How long a process gets between TERM and KILL.'.
		GtLWorkbenchSetting
			key: #endHookTimeout
			label: 'End hook timeout (s)'
			type: aDuration
			description: 'How long the whenEnded: blocks of an operation wait for the monitor''s next probe of its work session; after it they are told anyway, and the operation notes that the status may be stale.'.
		GtLWorkbenchSetting
			key: #stopAllTimeout
			label: 'Stop all timeout (s)'
			type: aDuration
			description: 'How long Stop all waits for the operations it cancels and for the work sessions it shuts down.'.
		GtLWorkbenchSetting
			key: #monitorPeriod
			label: 'Monitor period (s)'
			type: aDuration
			description: 'How often the monitor probes every work session (image, ports, control channel, agent) and renews the workbench''s lease.'.
		GtLWorkbenchSetting
			key: #transcriptPeriod
			label: 'Transcript period (s)'
			type: aDuration
			description: 'How often the monitor wakes up: each time it reads what the agents wrote to their transcripts, and it probes once the monitor period has passed.'.
		GtLWorkbenchSetting
			key: #transcriptChunksPerTick
			label: 'Transcript chunks per tick'
			type: anInteger
			description: 'How many chunks of one transcript the monitor reads each time it wakes up, so that a first read of a big transcript never delays the other work sessions.'.
		GtLWorkbenchSetting
			key: #backgroundPriority
			label: 'Priority of background work'
			type: anInteger
			description: 'The process priority of the monitor and of the operations. It stays below the UI (40) and below MCP requests (24), so background work never preempts them.'.
		GtLWorkbenchSetting
			key: #stopWorkSessionsOnQuit
			label: 'Stop work sessions whenever the workbench image quits'
			type: aBoolean
			description: 'When the workbench image quits, Stop all runs first. Off: running work sessions keep running, and the next start of the workbench image adopts them.'.
		GtLWorkbenchSetting
			key: #stopAllAtNextQuit
			label: 'Stop work sessions at the next quit only'
			type: aBoolean
			description: 'Stop all runs at the next quit of the workbench image only; that quit turns this setting off again.'.
		GtLWorkbenchSetting
			key: #workbenchToolsPort
			label: 'Port of the workbench tools'
			type: anInteger
			description: 'The port of the workbench image''s own MCP server, which the workbench image''s agent uses to control work sessions. Empty: the server is off; activation starts it again on this port.'.
		GtLWorkbenchSetting
			key: #workbenchAgentFolder
			label: 'Workbench agent folder'
			type: aPath
			description: 'The folder the workbench agent runs in, with its instructions and its MCP configuration. Empty: the layout''s default, ~/gt/Claude-workbench.'.
		GtLWorkbenchSetting
			key: #workbenchAgentSkillPages
			label: 'Skill pages of the workbench agent'
			type: GtLPageTitlesSettingType new
			description: 'The titles of the Lepiter pages that become skills of the workbench agent, one per line. Each page is written as .claude/skills/<name>/SKILL.md of the workbench agent folder when the workbench tools are served and when the agent opens; the agent loads it only when the user explicitly asks to use the Agent Workbench. Empty: no skill.'.
		GtLWorkbenchSetting
			key: #firstReleaseWithWorkbench
			label: 'First GT release with the workbench'
			type: GtLTextSettingType new
			description: 'The tag of the first GT release whose image carries the workbench code, such as v1.2.0. It tells whether a release carries workbench code of its own, for the agent image code of a new work session: by default an agent image takes the workbench image''s code only when its own is older or missing, so a release with newer workbench code keeps its own. Empty: the workbench image knows that a release has no workbench code only when the release is not newer than the workbench image''s own GT and that GT does not ship the workbench.'.
		GtLWorkbenchSetting
			key: #writesBeaconLogs
			label: 'Beacon log files'
			type: aBoolean
			description: 'While it holds the lease, the workbench image writes a Beacon log of what its operations and their steps, the MCP tool calls, the host calls, the lease, the ports and the monitor cycles did: logs/beacon-workbench-<VM session>-<instance>.jsonl under the root, one file per start of the image and workbench object in it (appended to when that workbench is activated again), which the Log view reads. Off: no file is written and the workbench emits no signal of its own; the host calls are still Beacon signals, which only a logger started by hand takes. The journal is written either way. A slow logger slows what emits: signals are delivered in the emitting process. The workbench deletes no log file: remove old ones by hand.'}
		, self setupTypesSettings , self codexSettings , self bedrockSettings
]

{ #category : 'settings' }
GtLWorkbenchSettings class >> bedrockSettings [
	"The Bedrock setup new work sessions start from (GtLWorkbench>>bedrockSetup); what they leave empty comes from the agent home's AWS configuration. The Settings view shows them only while the workbench offers Bedrock."

	| aText theSettings |
	aText := GtLTextSettingType new.
	theSettings := {GtLWorkbenchSetting
				key: #bedrockAwsProfile
				label: 'Bedrock: AWS profile'
				type: aText
				description: 'The AWS profile that new work sessions through Bedrock write into their agent folder (env.AWS_PROFILE of .claude/settings.local.json). Empty: the profile of the agent home''s ~/.aws/config (its only named profile, else its first SSO profile, else default).'.
			GtLWorkbenchSetting
				key: #bedrockAwsRegion
				label: 'Bedrock: AWS region'
				type: aText
				description: 'The AWS region that new work sessions through Bedrock write into their agent folder (env.AWS_REGION). Empty: the region of that profile in ~/.aws/config; Claude Code needs one, so without it a Bedrock session is refused.'.
			GtLWorkbenchSetting
				key: #bedrockModelIds
				label: 'Bedrock: model ids'
				type: GtLModelIdsSettingType new
				description: 'The Bedrock model id of each model family, as family=id pairs separated by commas (opus=<id>, sonnet=<id>); each becomes env.ANTHROPIC_DEFAULT_<FAMILY>_MODEL in the agent folder, so the alias picks that model. Empty: the cross-region ids for the region (eu.anthropic.claude-opus-5-5 in an eu- region, for instance).'.
			GtLWorkbenchSetting
				key: #bedrockAuthRefreshCommand
				label: 'Bedrock: AWS login refresh command'
				type: aText
				description: 'The command Claude Code runs when the AWS credentials are missing or expired (awsAuthRefresh). Empty: aws sso login --profile <profile> for an SSO profile of ~/.aws/config, else none.'}.
	theSettings do: [ :each | each forSetupType: GtLBedrockClaudeSetup ].
	^ theSettings
]

{ #category : 'settings' }
GtLWorkbenchSettings class >> codexSettings [
	"The settings of Codex runs besides its sign-in types. A request records them in its Codex settings, which the agent image reads too."

	^ {GtLWorkbenchSetting
			key: #codexWritesHooks
			label: 'Codex runs in Terminal write the workbench''s hooks'
			type: GtLBooleanSettingType new
			description: 'New Codex work sessions in Terminal write the workbench''s hooks into .codex/hooks.json, so the state of a run comes at once from the hooks. Codex stops at the start of the first run until you review them in /hooks (once: the hooks are the same text in every folder). Off: no hooks file; the id and the state are read from the rollout, a few seconds late, without permission prompts.'.
		GtLWorkbenchSetting
			key: #codexBypassesHookTrust
			label: 'Codex runs skip the review of hooks'
			type: GtLBooleanSettingType new
			description: 'New Codex work sessions in Terminal write the workbench''s hooks and start with --dangerously-bypass-hook-trust, so the hooks report the state of a run without being reviewed once in /hooks. The flag also skips the review of every other hook of that run. Implies codexWritesHooks.'}
]

{ #category : 'constants' }
GtLWorkbenchSettings class >> defaultChannelTimeout [
	^ 5 seconds
]

{ #category : 'constants' }
GtLWorkbenchSettings class >> defaultWorkbenchAgentSkillPageTitle [
	"The workbench's skill page: how the workbench agent controls work sessions."

	^ 'Agent Workbench: controlling work sessions (skill)'
]

{ #category : 'instance creation' }
GtLWorkbenchSettings class >> fromDictionary: aDictionary [
	^ self new readFromDictionary: aDictionary
]

{ #category : 'instance creation' }
GtLWorkbenchSettings class >> fromReading: aFormatReading [
	^ self new readReading: aFormatReading
]

{ #category : 'persistence' }
GtLWorkbenchSettings class >> jsonFormat [
	<gtLJsonFormat: #durable>
	^ GtLFileFormat
		named: 'settings.json'
		version: 3
		migrations: {GtLBlockFormatMigration
				from: 1
				description: 'the keys of the workbench image rename'
				do: [ :aDictionary :aContext |
					#(#('managerMcpPort' 'workbenchToolsPort') #('managerAgentFolder' 'workbenchAgentFolder') #('managerAgentSkillPages' 'workbenchAgentSkillPages') #('stopSessionsOnQuit' 'stopWorkSessionsOnQuit'))
						do: [ :aPair |
							aDictionary
								at: aPair first
								ifPresent: [ :aValue |
									aDictionary at: aPair second put: aValue.
									aDictionary removeKey: aPair first ] ].
					aDictionary ].
			GtLBlockFormatMigration
				from: 2
				description: 'the offered setup types are named by their form choice: Claude Code''s None is none, Codex''s Codex home is codexHome'
				do: [ :aDictionary :aContext |
					#(#('claudeSignInTypes' #('agentFolder' 'plain') 'none') #('codexSignInTypes' #('agentFolder') 'codexHome'))
						do: [ :aRename |
							aDictionary
								at: aRename first
								ifPresent: [ :theNames |
									theNames isArray
										ifTrue: [ aDictionary
												at: aRename first
												put: (theNames
														collect: [ :each | (aRename second includes: each) ifTrue: [ aRename third ] ifFalse: [ each ] ])
														asOrderedCollection removeDuplicates asArray ] ] ].
					aDictionary ]}
]

{ #category : 'accessing' }
GtLWorkbenchSettings class >> knownKeys [
	^ self all collect: [ :each | each jsonKey ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings class >> named: aKey ifNone: aBlock [
	^ self all detect: [ :each | each key = aKey asSymbol ] ifNone: aBlock
]

{ #category : 'accessing' }
GtLWorkbenchSettings class >> setupTypesSettings [
	"One setting per registered agent kind with setup types: claudeSignInTypes, and the key each other kind names."

	^ ((GtLFormChoices classesUnder: GtLAgentKind)
		select: [ :each | each setupTypesSettingKey notNil ])
		collect: [ :each | each setupTypesSetting ]
]

{ #category : 'instance creation' }
GtLWorkbenchSettings class >> unreadable: aProblem [
	"Default settings that are never written to settings.json: its file could not be read (aProblem)."

	^ self new setUnreadableProblem: aProblem
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> adapterInstallTimeout [
	"A cold install of the ACP adapter downloads about 460 MB."

	^ adapterInstallTimeout ifNil: [ 15 minutes ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> adapterInstallTimeout: aDuration [
	adapterInstallTimeout := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> agentHome [
	"The HOME of the agents the workbench starts, as a path; nil means the home of the account the image runs as (never the workbench image's HOME variable)."

	^ agentHome
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> agentHome: aPathString [
	agentHome := aPathString
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> agentLaunchTimeout [
	^ agentLaunchTimeout ifNil: [ 30 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> agentLaunchTimeout: aDuration [
	agentLaunchTimeout := aDuration
]

{ #category : 'converting' }
GtLWorkbenchSettings >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> backgroundPriority [
	"Below the UI (40) and below MCP requests (24): the monitor and operations never preempt them."

	^ backgroundPriority ifNil: [ Processor userBackgroundPriority - 10 ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> backgroundPriority: anInteger [
	backgroundPriority := anInteger
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAuthRefreshCommand [
	^ self bedrockSetup authRefreshCommand
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAuthRefreshCommand: aStringOrNil [
	self bedrockSetup authRefreshCommand: aStringOrNil
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAwsProfile [
	^ self bedrockSetup awsProfile
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAwsProfile: aStringOrNil [
	self bedrockSetup awsProfile: aStringOrNil
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAwsRegion [
	^ self bedrockSetup awsRegion
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAwsRegion: aStringOrNil [
	self bedrockSetup awsRegion: aStringOrNil
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockModelIds [
	^ self bedrockSetup modelIds ifEmpty: [ nil ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockModelIds: aDictionaryOrNil [
	self bedrockSetup modelIds: aDictionaryOrNil
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockSetup [
	"The Bedrock setup new work sessions start from; the four Bedrock settings are its values."

	^ bedrockSetup ifNil: [ bedrockSetup := GtLBedrockClaudeSetup new ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockSetup: aBedrockSetup [
	bedrockSetup := aBedrockSetup
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> channelTimeout [
	^ channelTimeout ifNil: [ self class defaultChannelTimeout ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> channelTimeout: aDuration [
	channelTimeout := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> claudeFolder [
	"The Claude folder as typed in the Settings view (~ allowed), or nil for Claude's default; GtLWorkbench>>#defaultClaudeFolder says what it means."

	^ claudeFolder
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> claudeFolder: aStringOrNil [
	claudeFolder := aStringOrNil
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> codexBypassesHookTrust [
	^ codexBypassesHookTrust ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> codexBypassesHookTrust: aBoolean [
	codexBypassesHookTrust := aBoolean
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> codexWritesHooks [
	^ codexWritesHooks ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> codexWritesHooks: aBoolean [
	codexWritesHooks := aBoolean
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> controlPortRange [
	^ controlPortRange ifNil: [ controlPortRange := #(9300 9349) ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> controlPortRange: aPair [
	controlPortRange := aPair
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> endHookTimeout [
	"How long a work session's end hook waits for the monitor's next probe before the whenEnded: blocks of an operation are told anyway: the probe comes within a monitor period, which can be longer than the core's 5 seconds."

	^ endHookTimeout ifNil: [ 60 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> endHookTimeout: aDuration [
	endHookTimeout := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> firstReleaseWithWorkbench [
	"The tag of the first GT release whose image carries the workbench code, or nil when no release does yet."

	^ firstReleaseWithWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> firstReleaseWithWorkbench: aTagOrNil [
	firstReleaseWithWorkbench := aTagOrNil
]

{ #category : 'persistence' }
GtLWorkbenchSettings >> forgetRefusedValueOf: aKey [
	refusedValues ifNotNil: [ refusedValues removeKey: aKey ifAbsent: [ nil ] ]
]

{ #category : 'persistence' }
GtLWorkbenchSettings >> formatReading [
	"How settings.json was read (its version and the steps that brought it to the current one); nil for settings that were never read."

	^ formatReading
]

{ #category : 'persistence' }
GtLWorkbenchSettings >> formatReading: aFormatReading [
	formatReading := aFormatReading
]

{ #category : 'gt-extensions' }
GtLWorkbenchSettings >> gtSettingsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Settings';
		priority: 10;
		question: 'How is this workbench configured (ports, timeouts, shutdown policy)?';
		items: [ self asDictionary associations ];
		column: 'Setting' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value printString ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> heartbeatPeriod [
	"How often an agent image rewrites its status file with a new heartbeat time."

	^ heartbeatPeriod ifNil: [ 10 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> heartbeatPeriod: aDuration [
	heartbeatPeriod := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> imageStartTimeout [
	^ imageStartTimeout ifNil: [ 120 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> imageStartTimeout: aDuration [
	imageStartTimeout := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> maxRunningImages [
	^ maxRunningImages ifNil: [ 6 ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> maxRunningImages: anInteger [
	maxRunningImages := anInteger
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> mcpPortRange [
	^ mcpPortRange ifNil: [ mcpPortRange := #(8300 8349) ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> mcpPortRange: aPair [
	mcpPortRange := aPair
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> monitorPeriod [
	^ monitorPeriod ifNil: [ 5 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> monitorPeriod: aDuration [
	monitorPeriod := aDuration
]

{ #category : 'persistence' }
GtLWorkbenchSettings >> noteRefusedValueOf: aKey because: aString [
	refusedValues ifNil: [ refusedValues := Dictionary new ].
	refusedValues at: aKey put: aString
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> otherPortRange [
	^ otherPortRange ifNil: [ otherPortRange := #(9400 9449) ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> otherPortRange: aPair [
	otherPortRange := aPair
]

{ #category : 'ports' }
GtLWorkbenchSettings >> portPlanAvoiding: thePorts [
	^ GtLPortPlan ranges: self portRangesByKind avoid: thePorts
]

{ #category : 'ports' }
GtLWorkbenchSettings >> portRangeForKind: aKind [
	"A kind that portRangesByKind does not name, such as a client daemon's, takes the other range."

	^ (self portPlanAvoiding: #()) rangeForKind: aKind
]

{ #category : 'ports' }
GtLWorkbenchSettings >> portRangeTextOfKind: aKind [
	^ GtLPortRangeSettingType new textOf: (self portRangeForKind: aKind)
]

{ #category : 'ports' }
GtLWorkbenchSettings >> portRangesByKind [
	"The one table of port ranges per service kind. Allocation (portRangeForKind:), the port plan of a descriptor and the monitor's probe all read it, so a client that adds a kind here changes all three."

	^ OrderedDictionary new
		at: 'mcp' put: self mcpPortRange;
		at: 'control' put: self controlPortRange;
		at: 'other' put: self otherPortRange;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> probeTimeout [
	"How long the monitor waits for the probe of one work session before it goes on with the others."

	^ probeTimeout ifNil: [ 10 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> probeTimeout: aDuration [
	probeTimeout := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> quitPolicyToggles [
	^ {'Stop work sessions whenever the workbench image quits' -> #stopWorkSessionsOnQuit.
		'Stop work sessions at the next quit only' -> #stopAllAtNextQuit}
]

{ #category : 'persistence' }
GtLWorkbenchSettings >> readFromDictionary: aDictionary [
	^ self readReading: (self class jsonFormat read: aDictionary)
]

{ #category : 'persistence' }
GtLWorkbenchSettings >> readProblem [
	"Why these settings must not be written to settings.json, or nil: the file could not be read, or a newer workbench wrote it."

	^ unreadableProblem
		ifNil: [ formatReading ifNotNil: [ :aReading | aReading readOnlyProblem ] ]
]

{ #category : 'persistence' }
GtLWorkbenchSettings >> readReading: aFormatReading [
	formatReading := aFormatReading.
	self class all do: [ :each | each read: aFormatReading dictionary into: self ].
	self keepUnknownKeysOf: aFormatReading dictionary
]

{ #category : 'persistence' }
GtLWorkbenchSettings >> refusedValueOf: aKey [
	"Why the value of settings.json for aKey was not taken, or nil."

	^ refusedValues ifNotNil: [ refusedValues at: aKey ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> saveTimeout [
	"Saving an image takes about as long as starting it."

	^ saveTimeout ifNil: [ self imageStartTimeout ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> saveTimeout: aDuration [
	saveTimeout := aDuration
]

{ #category : 'initialization' }
GtLWorkbenchSettings >> setUnreadableProblem: aProblem [
	unreadableProblem := aProblem
]

{ #category : 'setup types' }
GtLWorkbenchSettings >> setupTypesOf: anAgentKindClass [
	"The names of the setup types offered for that agent kind, in the order of the offer (GtLSetupTypesSettingType)."

	^ (setupTypes ifNil: [ Dictionary new ])
		at: anAgentKindClass setupTypesSettingKey
		ifAbsent: [ anAgentKindClass defaultSetupTypes ]
]

{ #category : 'setup types' }
GtLWorkbenchSettings >> setupTypesOf: anAgentKindClass put: theNamesOrNil [
	"nil: the agent kind's default."

	setupTypes ifNil: [ setupTypes := Dictionary new ].
	theNamesOrNil
		ifNil: [ setupTypes
				removeKey: anAgentKindClass setupTypesSettingKey
				ifAbsent: [ nil ] ]
		ifNotNil: [ setupTypes
				at: anAgentKindClass setupTypesSettingKey
				put: theNamesOrNil asArray ]
]

{ #category : 'testing' }
GtLWorkbenchSettings >> shouldStopWorkSessionsAtQuit [
	^ self stopWorkSessionsOnQuit or: [ self stopAllAtNextQuit ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopAllAtNextQuit [
	^ stopAllAtNextQuit ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopAllAtNextQuit: aBoolean [
	stopAllAtNextQuit := aBoolean
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopAllTimeout [
	^ stopAllTimeout ifNil: [ 2 minutes ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopAllTimeout: aDuration [
	stopAllTimeout := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopTimeout [
	"How long a stop waits for the image process to end after the quit request, before TERM and KILL."

	^ stopTimeout ifNil: [ 30 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopTimeout: aDuration [
	stopTimeout := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopWorkSessionsOnQuit [
	^ stopWorkSessionsOnQuit ifNil: [ false ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopWorkSessionsOnQuit: aBoolean [
	stopWorkSessionsOnQuit := aBoolean
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> terminateTimeout [
	"How long a process gets between TERM and KILL."

	^ terminateTimeout ifNil: [ 5 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> terminateTimeout: aDuration [
	terminateTimeout := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> transcriptChunksPerTick [
	"The monitor reads at most this many chunks of one transcript per tick, so a first read of a big transcript never stalls the hooks and probes of the other work sessions."

	^ transcriptChunksPerTick ifNil: [ 2 ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> transcriptChunksPerTick: anInteger [
	transcriptChunksPerTick := anInteger
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> transcriptPeriod [
	^ transcriptPeriod ifNil: [ 2 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> transcriptPeriod: aDuration [
	transcriptPeriod := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> unresponsiveAfter [
	"How long an agent image's processes may not run, as its pulse says, before the work session is Unresponsive."

	^ unresponsiveAfter ifNil: [ 20 seconds ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> unresponsiveAfter: aDuration [
	unresponsiveAfter := aDuration
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchAgentFolder [
	"The full name of the workbench agent folder, or nil for the layout's default."

	^ workbenchAgentFolder
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchAgentFolder: aString [
	workbenchAgentFolder := aString
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchAgentSkillPages [
	"The titles of the Lepiter pages that become skills of the workbench agent (GtLWorkbenchAgent>>#skillParts)."

	^ workbenchAgentSkillPages
		ifNil: [ {self class defaultWorkbenchAgentSkillPageTitle} ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchAgentSkillPages: theTitlesOrNil [
	workbenchAgentSkillPages := theTitlesOrNil
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchToolsPort [
	"The port of the workbench image's own MCP server, nil while it is off; activation restores it."

	^ workbenchToolsPort
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchToolsPort: anIntegerOrNil [
	workbenchToolsPort := anIntegerOrNil
]

{ #category : 'ports' }
GtLWorkbenchSettings >> workbenchToolsPortOrDefault [
	"The port the workbench tools are served or proposed on: the settings' port, else the last port of the MCP range. No work session is given it."

	^ self workbenchToolsPort ifNil: [ self mcpPortRange last ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> writesBeaconLogs [
	"On by default: the workbench image writes its Beacon log file while it holds the lease (GtLWorkbench>>#applyBeaconLogSetting)."

	^ writesBeaconLogs ifNil: [ true ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> writesBeaconLogs: aBoolean [
	writesBeaconLogs := aBoolean
]

{ #category : 'converting' }
GtLWorkbenchSettings >> writtenDictionary [
	| aDictionary |
	aDictionary := OrderedDictionary new.
	aDictionary
		at: self class jsonFormat versionKey
		put: self class jsonFormat version.
	self class all
		do: [ :each | aDictionary at: each jsonKey put: (each jsonValueIn: self) ].
	^ aDictionary
]
