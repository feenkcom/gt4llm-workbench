"
I am the settings of a workbench, kept in `settings.json` under its root, so that its ports, timeouts and policies are the user's choice rather than constants.

They come in groups: ports (the port range of each kind of service, the workbench MCP tools' port), times (the timeouts, the monitor's periods, the priority of background work), images (the limit of running images, the quit policy, the GT release of new agent images, the first GT release that carries the workbench code), agents (the agent home, the preferred run mode, the Claude folder, the workbench agent, the setup types offered per agent kind, the Codex hooks, Bedrock) and logs (Beacon log files). {{gtMethod:GtLWorkbenchSettings class>>#all}} lists every setting once, each a {{gtClass:GtLWorkbenchSetting}} that declares its key, group, label, type and default; my Settings view lists them by group.

I hold only the values set, in one dictionary keyed by setting ({{gtMethod:GtLWorkbenchSettings>>#at:}}, {{gtMethod:GtLWorkbenchSettings>>#at:put:}}); a setting without a value has its declaration's default. Code reads a setting through a one-line getter, such as {{gtMethod:GtLWorkbenchSettings>>#channelTimeout}}. A change by the user is an operation of the workbench ({{gtMethod:GtLWorkbench>>#change:to:}}); the settings the workbench sets itself (the one-shot quit override, the Bedrock settings, the workbench MCP tools' port) are written by {{gtMethod:GtLWorkbench>>#writeSettings:}}, which changes me only once the file is written.

The file itself, how it was read, the values its types refused and why it cannot be written, is {{gtClass:GtLWorkbenchSettingsFile}}'s. Keys this workbench does not know are kept as they are.
"
Class {
	#name : 'GtLWorkbenchSettings',
	#superclass : 'Object',
	#traits : 'TGtLKeepsUnknownKeys',
	#classTraits : 'TGtLKeepsUnknownKeys classTrait',
	#instVars : [
		'values'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'settings' }
GtLWorkbenchSettings class >> agentFolderSettings [
	"The agent folder of new work sessions unless their request chooses otherwise (GtLWorkbench>>#defaultSharedAgentFolderPolicy)."

	^ {GtLWorkbenchSetting
			key: #defaultSharedAgentFolder
			group: #agents
			label: 'Default shared agent folder'
			type: GtLSharedAgentFolderSettingType new
			default: [ nil ]
			description: 'The agent folder that new work sessions share unless their request chooses another. Empty: none, each work session gets a new folder of its own under <root>/agents/. The name of a shared agent folder (lower-case letters a-z, digits and -), such as default for <root>/agents-shared/default, made at the first start that uses it. The absolute path of an existing folder: that folder, by its real path. A new request takes the folder only while its folder configuration is that of the work session that configured the folder, or nobody configured it; otherwise it gets a new folder of its own, with a note that says why. The fit is made when the request is made and again after each edit of its folder configuration (its agent, instructions, skills, sign-in, MCP delivery); a plan of the request made before such an edit is stale, and its Run is refused. Work sessions on one folder share what Claude Code keeps per folder (its default memory, the transcripts'' project, the approvals, a CLAUDE.md kept by hand); its configuration is written once and written again by Refresh configuration. The New session form and launchWorkSession''s sharedAgentFolder, existingAgentFolder and newAgentFolder choose otherwise for one work session.'}
]

{ #category : 'accessing' }
GtLWorkbenchSettings class >> all [
	"Every setting of settings.json with its group and its default, in the order the editor shows them: the values, the file, the known keys and the editor read this list."

	| aDuration anInteger aBoolean aPath aRange aPort |
	aDuration := GtLDurationSettingType new.
	anInteger := GtLIntegerSettingType new.
	aBoolean := GtLBooleanSettingType new.
	aPath := GtLPathSettingType new.
	aRange := GtLPortRangeSettingType new.
	aPort := GtLPortSettingType new.
	^ {GtLMcpPortRangeSetting
			key: #mcpPortRange
			group: #ports
			label: 'MCP ports of the work sessions'
			type: aRange
			default: [ #(8300 8349) ]
			description: 'The ports the workbench chooses from, first and last included, for the MCP servers of a work session whose port the request leaves empty. Its last port is the proposed port of the workbench MCP tools, so a range of one port needs the workbench MCP tools'' port set outside it.'.
		GtLWorkbenchSetting
			key: #controlPortRange
			group: #ports
			label: 'Control ports of the work sessions'
			type: aRange
			default: [ #(9300 9349) ]
			description: 'The ports the workbench chooses from, first and last included, for the control channel (PharoLink) of a work session.'.
		GtLWorkbenchSetting
			key: #otherPortRange
			group: #ports
			label: 'Other ports of the work sessions'
			type: aRange
			default: [ #(9400 9449) ]
			description: 'The ports the workbench chooses from, first and last included, for every other service of a work session, such as a daemon that a client hook starts.'.
		GtLWorkbenchSetting
			key: #agentHome
			group: #agents
			label: 'Agent HOME'
			type: aPath
			description: 'The HOME of the agents the workbench starts, unless their profile sets HOME itself. Empty: the home of the account the image runs as, never the HOME variable of the workbench image.'.
		(GtLWorkbenchSetting
			key: #claudeFolder
			group: #agents
			label: 'Claude folder'
			type: GtLHomePathSettingType new
			description: 'The Claude folder (CLAUDE_CONFIG_DIR) that new requests for Claude Code and the workbench agent start from: its login, settings, skills and the conversations the New session form offers to continue. Empty or ~/.claude is Claude''s default in the agent home (~); a request can choose another folder, and a change reaches the next new request.')
			referencePage: 'Agent Workbench: agents (reference)'.
		GtLWorkbenchSetting
			key: #maxRunningImages
			group: #images
			label: 'Running images at most'
			type: anInteger
			default: [ 6 ]
			description: 'How many agent images may run or start at the same time. Running images and the operations that start one both count; while the limit is reached, Create and Start are refused with the reason.'.
		GtLWorkbenchSetting
			key: #imageStartTimeout
			group: #times
			label: 'Image start timeout (s)'
			type: aDuration
			default: [ 120 seconds ]
			description: 'How long Create and Start wait for an agent image to report that it is ready, before they fail.'.
		GtLWorkbenchSetting
			key: #agentLaunchTimeout
			group: #times
			label: 'Agent launch timeout (s)'
			type: aDuration
			default: [ 30 seconds ]
			description: 'How long the workbench waits for a started agent, in Terminal or through ACP, to report that it runs, before the launch fails.'.
		GtLWorkbenchSetting
			key: #adapterInstallTimeout
			group: #times
			label: 'ACP adapter install timeout (s)'
			type: aDuration
			default: [ 15 minutes ]
			description: 'How long the install of the ACP adapter may take. A first install downloads about 460 MB.'.
		GtLWorkbenchSetting
			key: #channelTimeout
			group: #times
			label: 'Control channel timeout (s)'
			type: aDuration
			default: [ self defaultChannelTimeout ]
			description: 'How long one call through the control channel to an agent image may take, before it counts as timed out.'.
		GtLWorkbenchSetting
			key: #probeTimeout
			group: #times
			label: 'Probe timeout (s)'
			type: aDuration
			default: [ 10 seconds ]
			description: 'How long the monitor waits for the probe of one work session, before it goes on with the others.'.
		GtLWorkbenchSetting
			key: #unresponsiveAfter
			group: #times
			label: 'Not responding after (s)'
			type: aDuration
			default: [ 20 seconds ]
			description: 'How long the processes of an agent image may not run, as the pulse of its watchdog says, before its work session is Unresponsive, with Stop image (which cannot save then), Stop without saving and Kill offered at once.'.
		GtLWorkbenchSetting
			key: #heartbeatPeriod
			group: #times
			label: 'Heartbeat period of the images (s)'
			type: aDuration
			default: [ 10 seconds ]
			description: 'How often an agent image rewrites its status file with a new heartbeat time. An image takes the period at its next start.'.
		GtLWorkbenchSetting
			key: #stopTimeout
			group: #times
			label: 'Stop timeout (s)'
			type: aDuration
			default: [ 30 seconds ]
			description: 'How long a stop waits for the agent image to end after it was asked to quit, before it sends TERM and then KILL.'.
		GtLWorkbenchSetting
			key: #saveTimeout
			group: #times
			label: 'Save timeout (s)'
			type: aDuration
			default: [ :theSettings | theSettings imageStartTimeout ]
			description: 'How long Stop waits for an agent image to save itself and quit. By default as long as the image start timeout: saving an image takes about as long as starting it.'.
		GtLWorkbenchSetting
			key: #terminateTimeout
			group: #times
			label: 'Terminate timeout (s)'
			type: aDuration
			default: [ 5 seconds ]
			description: 'How long a process gets between TERM and KILL.'.
		GtLWorkbenchSetting
			key: #endHookTimeout
			group: #times
			label: 'End hook timeout (s)'
			type: aDuration
			default: [ 60 seconds ]
			description: 'How long the whenEnded: blocks of an operation wait for the monitor''s next probe of its work session; after it they run anyway, and the operation notes that the status may be stale.'.
		GtLWorkbenchSetting
			key: #stopAllTimeout
			group: #times
			label: 'Stop all timeout (s)'
			type: aDuration
			default: [ 2 minutes ]
			description: 'How long Stop all waits for the operations it cancels and for the work sessions it shuts down.'.
		GtLWorkbenchSetting
			key: #monitorPeriod
			group: #times
			label: 'Monitor period (s)'
			type: aDuration
			default: [ 5 seconds ]
			description: 'How often the monitor probes every work session (image, ports, control channel, agent) and renews the workbench''s lease.'.
		GtLWorkbenchSetting
			key: #transcriptPeriod
			group: #times
			label: 'Transcript period (s)'
			type: aDuration
			default: [ 2 seconds ]
			description: 'How often the monitor wakes up: each time it reads what the agents wrote to their transcripts, and it probes once the monitor period has passed.'.
		GtLWorkbenchSetting
			key: #transcriptChunksPerTick
			group: #times
			label: 'Transcript chunks per tick'
			type: anInteger
			default: [ 2 ]
			description: 'How many chunks of one transcript the monitor reads each time it wakes up, so that a first read of a big transcript never delays the other work sessions.'.
		GtLWorkbenchSetting
			key: #backgroundPriority
			group: #times
			label: 'Priority of background work'
			type: anInteger
			default: [ Processor userBackgroundPriority - 10 ]
			description: 'The process priority of the monitor and of the operations. It stays below the UI (40) and below MCP requests (24), so background work never preempts them.'.
		GtLWorkbenchSetting
			key: #stopWorkSessionsOnQuit
			group: #images
			label: 'Stop work sessions whenever the workbench image quits'
			type: aBoolean
			default: [ false ]
			description: 'When the workbench image quits, Stop all runs first. Off: running work sessions keep running, and the next start of the workbench image adopts them.'.
		GtLWorkbenchSetting
			key: #stopAllAtNextQuit
			group: #images
			label: 'Stop work sessions at the next quit only'
			type: aBoolean
			default: [ false ]
			description: 'Stop all runs at the next quit of the workbench image only; that quit turns this setting off again.'.
		GtLWorkbenchSetting
			key: #workbenchMcpToolsPort
			group: #ports
			label: 'Port of the workbench MCP tools'
			type: aPort
			description: 'The port of the workbench image''s own MCP server, which the workbench image''s agent uses to control work sessions. Empty: the server is off; activation starts it again on this port.'.
		GtLWorkbenchSetting
			key: #workbenchAgentFolder
			group: #agents
			label: 'Workbench agent folder'
			type: aPath
			description: 'The folder the workbench agent runs in, with its instructions and its MCP configuration. Empty: the layout''s default, ~/gt/Claude-workbench.'.
		GtLWorkbenchSetting
			key: #workbenchAgentSkillPages
			group: #agents
			label: 'Skill pages of the workbench agent'
			type: GtLPageTitlesSettingType new
			default: [ {self defaultWorkbenchAgentSkillPageTitle} ]
			description: 'The titles of the Lepiter pages that become skills of the workbench agent, one per line. Each page is written as .claude/skills/<name>/SKILL.md of the workbench agent folder when the workbench MCP tools are served and when the agent opens; the agent loads it only when the user explicitly asks to use the Agent Workbench. Empty: no skill.'.
		GtLWorkbenchSetting
			key: #firstReleaseWithWorkbench
			group: #images
			label: 'First GT release with the workbench'
			type: GtLTextSettingType new
			description: 'The tag of the first GT release whose image carries the workbench code, such as v1.2.0. It tells whether a release carries workbench code of its own, for the agent image code of a new work session: by default an agent image takes the workbench image''s code only when its own is older or missing, so a release with newer workbench code keeps its own. Empty: the workbench image knows that a release has no workbench code only when the release is not newer than the workbench image''s own GT and that GT does not ship the workbench.'.
		GtLWorkbenchSetting
			key: #releaseOfNewImages
			group: #images
			label: 'GT release of new agent images'
			type: GtLReleaseChoiceSettingType new
			default: [ GtLReleaseChoice latest ]
			description: 'The GT release a new agent image downloads while its request follows this setting, as the built-in profiles do. latest: the latest release on GitHub, looked up in the background at most once an hour; while it is not known, this workbench image''s release, with a note. workbenchImage: the release this workbench image runs, or the one a development build came after. Or a release tag such as v1.2.0, not older than '
					, GtLReleaseImageSource oldestSupportedTag
					, '. The New session form and launchWorkSession''s releaseTag choose otherwise for one work session. Empty: latest.'.
		GtLWorkbenchSetting
			key: #writesBeaconLogs
			group: #logs
			label: 'Beacon log files'
			type: aBoolean
			default: [ true ]
			description: 'While it holds the lease, the workbench image writes a Beacon log of what its operations and their steps, the MCP tool calls, the host calls, the lease, the ports and the monitor cycles did: logs/beacon-workbench-<VM session>-<instance>.jsonl under the root, one file per start of the image and workbench object in it (appended to when that workbench is activated again), which the Log view reads. Off: no file is written and the workbench emits no signal of its own; the host calls are still Beacon signals, which only a logger started by hand takes. The journal is written either way. A slow logger slows what emits: signals are delivered in the emitting process. The workbench deletes no log file: remove old ones by hand.'}
		, self runModeSettings , self memorySettings , self agentFolderSettings
		, self setupTypesSettings , self codexSettings , self bedrockSettings
]

{ #category : 'settings' }
GtLWorkbenchSettings class >> bedrockSettings [
	"The Bedrock setup new work sessions start from (GtLWorkbench>>bedrockSetup); what they leave empty comes from the agent home's AWS configuration. The Settings view shows them only while the workbench offers Bedrock."

	| aText theSettings |
	aText := GtLTextSettingType new.
	theSettings := {GtLWorkbenchSetting
				key: #bedrockAwsProfile
				group: #agents
				label: 'Bedrock: AWS profile'
				type: aText
				description: 'The AWS profile that new work sessions through Bedrock write into their agent folder (env.AWS_PROFILE of .claude/settings.local.json). Empty: the profile of the agent home''s ~/.aws/config (its only named profile, else its first SSO profile, else default).'.
			GtLWorkbenchSetting
				key: #bedrockAwsRegion
				group: #agents
				label: 'Bedrock: AWS region'
				type: aText
				description: 'The AWS region that new work sessions through Bedrock write into their agent folder (env.AWS_REGION). Empty: the region of that profile in ~/.aws/config; Claude Code needs one, so without it a Bedrock session is refused.'.
			GtLWorkbenchSetting
				key: #bedrockModelIds
				group: #agents
				label: 'Bedrock: model ids'
				type: GtLModelIdsSettingType new
				description: 'The Bedrock model id of each model family, as family=id pairs separated by commas (opus=<id>, sonnet=<id>); each becomes env.ANTHROPIC_DEFAULT_<FAMILY>_MODEL in the agent folder, so the alias picks that model. Empty: the cross-region ids for the region (eu.anthropic.claude-opus-5-5 in an eu- region, for instance).'.
			GtLWorkbenchSetting
				key: #bedrockAuthRefreshCommand
				group: #agents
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
			group: #agents
			label: 'Codex runs in Terminal write the workbench''s hooks'
			type: GtLBooleanSettingType new
			default: [ false ]
			description: 'New Codex work sessions in Terminal write the workbench''s hooks into .codex/hooks.json, so the state of a run comes at once from the hooks. Codex stops at the start of the first run until you review them in /hooks (once: the hooks are the same text in every folder). Off: no hooks file; the id and the state are read from the rollout, a few seconds late, without permission prompts.'.
		GtLWorkbenchSetting
			key: #codexBypassesHookTrust
			group: #agents
			label: 'Codex runs skip the review of hooks'
			type: GtLBooleanSettingType new
			default: [ false ]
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

{ #category : 'accessing' }
GtLWorkbenchSettings class >> groups [
	"The groups of the settings, in the order the views show them."

	^ #(#ports #times #images #agents #logs)
]

{ #category : 'persistence' }
GtLWorkbenchSettings class >> jsonFormat [
	<gtLJsonFormat: #durable>
	^ GtLFileFormat named: 'settings.json' version: 1
]

{ #category : 'accessing' }
GtLWorkbenchSettings class >> knownKeys [
	^ self all collect: [ :each | each jsonKey ]
]

{ #category : 'settings' }
GtLWorkbenchSettings class >> memorySettings [
	"The memory Claude Code keeps in new work sessions unless their request chooses otherwise (GtLWorkbench>>#memoryOfNewWorkSessions)."

	^ {GtLWorkbenchSetting
			key: #memoryOfNewWorkSessions
			group: #agents
			label: 'Claude Code memory of new work sessions'
			type: GtLMemorySettingType new
			default: [ nil ]
			description: 'The memory of Claude Code in a new work session. Empty: Claude''s default, the memory of the agent folder''s project in the Claude folder, which every work session started in that folder (or in that git repository) shares. The name of a memory folder (lower-case letters a-z, digits and -), such as team for <root>/memories/team, made at the first launch that uses it. An absolute path: that folder. off: no memory. The New session form and launchWorkSession''s memory choose otherwise for one work session; the header of a work session changes it for its next run, also while a run in a Terminal is alive. Codex keeps memories per Codex home and has its own choice.'}
]

{ #category : 'accessing' }
GtLWorkbenchSettings class >> named: aKey ifNone: aBlock [
	^ self all detect: [ :each | each key = aKey asSymbol ] ifNone: aBlock
]

{ #category : 'settings' }
GtLWorkbenchSettings class >> runModeSettings [
	"Where the agents of new work sessions run unless their request chooses otherwise (GtLWorkbenchSettings>>#runModeFor:)."

	^ {GtLWorkbenchSetting
			key: #preferredRunMode
			group: #agents
			label: 'Preferred run mode'
			type: GtLRunModeSettingType new
			default: [ GtLTerminalRunMode new formChoice ]
			description: 'Where the agent of a new work session runs: Terminal (its command line in a terminal window, the default) or ACP (inside the agent image, in its ACP tab), written terminal or acp; empty is the default. The New session form and launchWorkSession start in it when the agent can run in it, else in the first run mode the agent can run in, and the form says so; a work session then keeps the run mode it was last started in or set to.'}
]

{ #category : 'accessing' }
GtLWorkbenchSettings class >> setupTypesSettings [
	"One setting per registered agent kind with setup types: claudeSetupTypes, and the key each other kind names."

	^ ((GtLFormChoices classesUnder: GtLAgentKind)
		select: [ :each | each setupTypesSettingKey notNil ])
		collect: [ :each | each setupTypesSetting ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> adapterInstallTimeout [
	^ self at: #adapterInstallTimeout
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> agentHome [
	^ self at: #agentHome
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> agentLaunchTimeout [
	^ self at: #agentLaunchTimeout
]

{ #category : 'converting' }
GtLWorkbenchSettings >> asDictionary [
	^ self withUnknownKeys: self writtenDictionary
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> at: aKey [
	"The value of the setting of that key: the one set, else its declared default."

	^ values
		at: aKey asSymbol
		ifAbsent: [ (self class
				named: aKey
				ifNone: [ ^ self error: 'no setting named ' , aKey printString ])
				defaultIn: self ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> at: aKey put: aValueOrNil [
	"nil sets the setting back to its default."

	(self class named: aKey ifNone: [ nil ])
		ifNil: [ ^ self error: 'no setting named ' , aKey printString ].
	aValueOrNil
		ifNil: [ values removeKey: aKey asSymbol ifAbsent: [ nil ] ]
		ifNotNil: [ values at: aKey asSymbol put: aValueOrNil ].
	^ aValueOrNil
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> backgroundPriority [
	^ self at: #backgroundPriority
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAuthRefreshCommand [
	^ self at: #bedrockAuthRefreshCommand
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAwsProfile [
	^ self at: #bedrockAwsProfile
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockAwsRegion [
	^ self at: #bedrockAwsRegion
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockModelIds [
	^ self at: #bedrockModelIds
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockSetup [
	"The Bedrock setup new work sessions start from, made of the four Bedrock settings."

	^ GtLBedrockClaudeSetup new
		awsProfile: self bedrockAwsProfile;
		awsRegion: self bedrockAwsRegion;
		authRefreshCommand: self bedrockAuthRefreshCommand;
		modelIds: self bedrockModelIds;
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> bedrockValuesOf: aBedrockSetup [
	"The four Bedrock settings that its profile, region, model ids and login refresh give (GtLWorkbench>>#useBedrockSettingsOf:)"

	^ OrderedDictionary new
		at: #bedrockAwsProfile put: aBedrockSetup awsProfile;
		at: #bedrockAwsRegion put: aBedrockSetup awsRegion;
		at: #bedrockAuthRefreshCommand put: aBedrockSetup authRefreshCommand;
		at: #bedrockModelIds put: (aBedrockSetup modelIds ifEmpty: [ nil ]);
		yourself
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> channelTimeout [
	^ self at: #channelTimeout
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> claudeFolder [
	^ self at: #claudeFolder
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> codexBypassesHookTrust [
	^ self at: #codexBypassesHookTrust
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> codexWritesHooks [
	^ self at: #codexWritesHooks
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> controlPortRange [
	^ self at: #controlPortRange
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> defaultSharedAgentFolder [
	"The text of the setting Default shared agent folder: nil for none, a shared agent folder's name or an absolute path (GtLWorkbench>>#defaultSharedAgentFolderPolicy)."

	^ self at: #defaultSharedAgentFolder
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> endHookTimeout [
	^ self at: #endHookTimeout
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> firstReleaseWithWorkbench [
	^ self at: #firstReleaseWithWorkbench
]

{ #category : 'gt-extensions' }
GtLWorkbenchSettings >> gtSettingsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Settings';
		priority: 10;
		question: 'How is this workbench configured, by group (ports, times, images, agents, logs), and which values are not their default (in bold)?';
		items: [ self class all
				asSortedCollection: [ :a :b | (self class groups indexOf: a group) <= (self class groups indexOf: b group) ] ];
		column: 'Group'
			text: [ :each | each group ]
			width: 70;
		column: 'Setting' text: [ :each | each label ];
		column: 'Value' text: [ :each | self valueTextOf: each ];
		send: [ :each | each ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> heartbeatPeriod [
	^ self at: #heartbeatPeriod
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> imageStartTimeout [
	^ self at: #imageStartTimeout
]

{ #category : 'initialization' }
GtLWorkbenchSettings >> initialize [
	super initialize.
	values := Dictionary new
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> isSet: aKey [
	"Whether the setting of that key has a value of its own, not its declaration's default"

	^ values includesKey: aKey asSymbol
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> maxRunningImages [
	^ self at: #maxRunningImages
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> mcpPortRange [
	^ self at: #mcpPortRange
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> memoryOfNewWorkSessions [
	"The text of the setting Claude Code memory of new work sessions: nil for Claude's default, off, a memory folder's name or an absolute path (GtLClaudeMemory class>>#fromText:in:)."

	^ self at: #memoryOfNewWorkSessions
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> monitorPeriod [
	^ self at: #monitorPeriod
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> otherPortRange [
	^ self at: #otherPortRange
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

{ #category : 'copying' }
GtLWorkbenchSettings >> postCopy [
	values := values copy.
	unknownKeys := unknownKeys copy
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> preferredRunMode [
	"The run mode choice new work sessions start in: #terminal (the default) or #acp (GtLRunModeSettingType)."

	^ self at: #preferredRunMode
]

{ #category : 'printing' }
GtLWorkbenchSettings >> printOn: aStream [
	aStream
		nextPutAll: 'workbench settings, ';
		print: values size;
		nextPutAll: ' set'
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> probeTimeout [
	^ self at: #probeTimeout
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> quitPolicyToggles [
	^ {'Stop work sessions whenever the workbench image quits' -> #stopWorkSessionsOnQuit.
		'Stop work sessions at the next quit only' -> #stopAllAtNextQuit}
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> releaseOfNewImages [
	"Which GT release a new agent image downloads when its request follows the setting, as the built-in profiles do (GtLReleaseChoice). A value that would follow this very setting, which only a script can set, gives the default."

	| aChoice |
	aChoice := self at: #releaseOfNewImages.
	^ aChoice followsTheSetting
		ifTrue: [ (self class named: #releaseOfNewImages ifNone: [ nil ]) defaultIn: self ]
		ifFalse: [ aChoice ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> runModeFor: anAgentKind [
	"Where a new agent of anAgentKind runs: the Preferred run mode when anAgentKind can run in it, else the first run mode of an agent it can run in (GtLAgentRunMode class>>#agentFormChoices)."

	^ ({self preferredRunMode} , GtLAgentRunMode agentFormChoices
		collect: [ :aChoice | (GtLAgentRunMode formChoiceClassAt: aChoice) new ])
		detect: [ :aRunMode | (aRunMode refusalToRun: anAgentKind) isNil ]
		ifNone: [ GtLTerminalRunMode new ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> saveTimeout [
	^ self at: #saveTimeout
]

{ #category : 'setup types' }
GtLWorkbenchSettings >> setupTypesOf: anAgentKindClass [
	"The names of the setup types offered for that agent kind, in the order of the offer (GtLSetupTypesSettingType)."

	^ self at: anAgentKindClass setupTypesSettingKey
]

{ #category : 'testing' }
GtLWorkbenchSettings >> shouldStopWorkSessionsAtQuit [
	^ self stopWorkSessionsOnQuit or: [ self stopAllAtNextQuit ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopAllAtNextQuit [
	^ self at: #stopAllAtNextQuit
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopAllTimeout [
	^ self at: #stopAllTimeout
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopTimeout [
	^ self at: #stopTimeout
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> stopWorkSessionsOnQuit [
	^ self at: #stopWorkSessionsOnQuit
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> terminateTimeout [
	^ self at: #terminateTimeout
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> transcriptChunksPerTick [
	^ self at: #transcriptChunksPerTick
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> transcriptPeriod [
	^ self at: #transcriptPeriod
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> unresponsiveAfter [
	^ self at: #unresponsiveAfter
]

{ #category : 'gt-extensions' }
GtLWorkbenchSettings >> valueTextOf: aSetting [
	"The text of its value, marked when it is not the default."

	| aText |
	aText := aSetting valueTextIn: self.
	^ (values includesKey: aSetting key)
		ifTrue: [ aText asRopedText bold ]
		ifFalse: [ aText ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchAgentFolder [
	^ self at: #workbenchAgentFolder
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchAgentSkillPages [
	^ self at: #workbenchAgentSkillPages
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> workbenchMcpToolsPort [
	^ self at: #workbenchMcpToolsPort
]

{ #category : 'ports' }
GtLWorkbenchSettings >> workbenchMcpToolsPortOrDefault [
	"The port the workbench MCP tools are served or proposed on: the settings' port, else the last port of the MCP range. No work session is given it."

	^ self workbenchMcpToolsPort ifNil: [ self mcpPortRange last ]
]

{ #category : 'accessing' }
GtLWorkbenchSettings >> writesBeaconLogs [
	^ self at: #writesBeaconLogs
]

{ #category : 'converting' }
GtLWorkbenchSettings >> writtenDictionary [
	| aDictionary |
	aDictionary := OrderedDictionary new.
	aDictionary
		at: self class jsonFormat versionKey
		put: self class jsonFormat version.
	self class all
		do: [ :each | aDictionary at: each jsonKey put: (each writtenJsonIn: self) ].
	^ aDictionary
]
