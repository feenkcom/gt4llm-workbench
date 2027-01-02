"
I am one kind of operation a work session or the workbench can be asked for, such as Stop image or Delete: an entry of the workbench's registry.

A kind says what can be asked and when; it does not run anything. I hold my key, my label and my description, my gate (the states of a work session that allow me and the conditions I need besides them, {{gtClass:GtLOperationCondition}}), and the typed planner that plans my operations from their facts ({{gtMethod:GtLOperationKind>>#planner:}}).

- My label is the one every menu, header button, preview and Help shows; my description ({{gtMethod:GtLOperationKind>>#description:}}) says in two or three sentences what I do, for the previews, Help, the Plan view of my operations and my MCP tool.
- My menu group ({{gtMethod:GtLOperationKind>>#menuGroup:}}), such as Start, Stop or Agent, places my item: the group decides whether I am in the Lifecycle or the Actions menu ({{gtMethod:GtLWorkSessionMenuItem class>>#menuGroups}}).
- A header action ({{gtMethod:GtLOperationKind>>#beHeaderAction}}) also has a button in the header of the work session tool, the same item as in my menu.
- An agent launch ({{gtMethod:GtLOperationKind>>#beAgentLaunch}}) starts the agent, so its items say where and are offered in the other run mode too.

My other flags say how the UI and the rules treat me: starts or replaces the image, destructive, shows its plan before it runs, offered by no menu ({{gtMethod:GtLOperationKind>>#beWithoutMenuItem}}: Rename, which only a script asks for, and the held processes, which the Processes view offers with its buttons), or a kind of the workbench target rather than of a work session ({{gtMethod:GtLOperationKind>>#beOnTheWorkbench}}: Stop all, Delete unused, a change of a setting).

Each built-in kind is a class-side method marked with the pragma {{gtPragma:gtLWorkbenchOperationKind:}}, as {{gtMethod:GtLOperationKind class>>#stopImage}}; a client package adds a kind the same way, as an extension method with a planner of its own, and {{gtClass:GtLOperationRegistry}} finds it. {{gtMethod:GtLOperationKind>>#refusalReasonIn:}} answers why a work session's status refuses me now, or nil; the menus, the Gates view and the submissions all ask it.
"
Class {
	#name : 'GtLOperationKind',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'description',
		'menuGroup',
		'stateKeys',
		'conditions',
		'defaultArguments',
		'userAction',
		'isHeaderAction',
		'startsImage',
		'isDestructive',
		'showsItsPlan',
		'journalsInParent',
		'plannerClass',
		'hasMenuItem',
		'isOnTheWorkbench',
		'replacesTheImage',
		'launchesTheAgent'
	],
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'built-in kinds' }
GtLOperationKind class >> answerAgent [
	"In the Actions menu: its own action lists the pending requests with their options (GtLPendingAgentRequests); the operation takes the chosen answer."

	<gtLWorkbenchOperationKind: 91>
	^ (self
		key: #answerAgent
		label: 'Answer the agent'
		states: #(#running #adopted))
		description: 'Answers a permission request the agent waits on. Its page lists the pending requests with their options, and the agent gets the one you choose.';
		menuGroup: #Agent;
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsPendingRequest;
		defaultArguments: [ :aWorkSession | nil ];
		planner: GtLAnswerAgentPlanner;
		userAction: [ :aWorkSession :anElement | anElement phlow spawnObject: (GtLPendingAgentRequests workSession: aWorkSession) ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> changeCodePolicy [
	"In the Lifecycle menu of a stopped work session: its own action lists the code policies with what each would do (GtLCodePolicyPage); the operation takes the chosen one."

	<gtLWorkbenchOperationKind: 155>
	^ (self
		key: #changeCodePolicy
		label: 'Change agent image code'
		states: #(#stopped #incomplete))
		description: 'Chooses the rule by which the agent image takes the workbench code at its next start. Its page lists each rule with what it would do now; nothing changes in the image until it starts.';
		menuGroup: #Installation;
		defaultArguments: [ :aWorkSession | nil ];
		planner: GtLChangeCodePolicyPlanner;
		userAction: [ :aWorkSession :anElement | anElement phlow spawnObject: (GtLCodePolicyPage workSession: aWorkSession) ];
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> changeRunMode [
	"Offered by the header's Runs in row and by the start choices in another run mode, whose plans begin with its steps; no menu has it."

	<gtLWorkbenchOperationKind: 156>
	^ (self
		key: #changeRunMode
		label: 'Change where the agent runs'
		states: #(#stopped #incomplete #running #adopted))
		description: 'Chooses where the agent runs from its next start on, Terminal or ACP, with the same conversation; the replaced run mode is kept for a change back. Where the model has no auto permission mode, Terminal falls back to manual and ACP to accept edits. Refused while an agent run is alive or of unknown liveness.';
		menuGroup: #Agent;
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsNoAgentRun;
		needs: GtLOperationCondition needsWritableDescriptor;
		defaultArguments: [ :aWorkSession | aWorkSession runMode formChoice ];
		planner: GtLChangeRunModePlanner;
		beWithoutMenuItem;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> changeSetting [
	"An operation on the workbench target (GtLWorkbench>>#change:to:)."

	<gtLWorkbenchOperationKind: 220>
	^ (self
		key: #changeSetting
		label: 'Change a setting'
		states: #())
		description: 'Changes one setting of the workbench to a new value, written into its settings.json. A value the setting refuses is refused with the reason.';
		planner: GtLChangeSettingPlanner;
		beOnTheWorkbench;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> closeWorlds [
	<gtLWorkbenchOperationKind: 96>
	^ (self
		key: #closeWorlds
		label: 'Close all worlds'
		states: #(#running #adopted))
		description: 'Closes every GT window of the running image. The image keeps running headless, with its services up.';
		menuGroup: #Worlds;
		needs: GtLOperationCondition needsWindowedVm;
		planner: GtLCloseWorldsPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> continueConversation [
	<gtLWorkbenchOperationKind: 80>
	^ (self
		key: #continueConversation
		label: 'Continue the conversation'
		states: #(#running #adopted))
		description: 'Continues the current conversation in the running image: in the live run when it waits for you, else in a new run of the agent. The Chat''s composer sends a prompt with it; from a menu the prompt is empty.';
		menuGroup: #Agent;
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsContinuableConversation;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch continueConversationWith: '' ];
		planner: GtLContinueConversationPlanner;
		beAgentLaunch;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> create [
	<gtLWorkbenchOperationKind: 10>
	^ (self
		key: #create
		label: 'Create'
		states: #())
		description: 'Makes a new work session from a request: its folder, its installation, the start of its image and the first launch of its agent. The New session form asks for it.';
		planner: GtLCreatePlanner;
		beImageStart;
		beJournalingInParent;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> debugStartup [
	<gtLWorkbenchOperationKind: 135>
	^ (self
		key: #debugStartup
		label: 'Debug startup'
		states: #(#startupFailed))
		description: 'Shows which startup step of the image failed, with its message and stack. It changes nothing.';
		menuGroup: #Problems;
		planner: GtLDebugStartupPlanner;
		userAction: [ :aWorkSession :anElement | 
			| anOperation |
			anOperation := aWorkSession submitOperation: #debugStartup.
			anElement phlow spawnObject: aWorkSession startupFailure.
			anOperation ];
		beHeaderAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> delete [
	<gtLWorkbenchOperationKind: 160>
	^ (self
		key: #delete
		label: 'Delete'
		states: #(#stopped #incomplete #descriptorProblem))
		description: 'Moves the session folder to the trash and takes the work session off the list. Work that exists nowhere else, such as uncommitted git work in its repositories or the image''s own changes, is shown in the plan, and you confirm it.';
		menuGroup: #Removal;
		planner: GtLDeletePlanner;
		beShowingItsPlan;
		beDestructive;
		beJournalingInParent;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> deleteUnused [
	"An operation on the workbench target (GtLWorkbench>>#deleteUnusedSince:)."

	<gtLWorkbenchOperationKind: 210>
	^ (self
		key: #deleteUnused
		label: 'Delete unused work sessions'
		states: #())
		description: 'Deletes every work session nobody used since a date, one Delete each. A Delete that would lose work is refused, and that work session stays.';
		planner: GtLDeleteUnusedPlanner;
		beOnTheWorkbench;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> deleteWithAgentFolder [
	<gtLWorkbenchOperationKind: 170>
	^ (self
		key: #deleteWithAgentFolder
		label: 'Delete with agent folder'
		states: #(#stopped #incomplete))
		description: 'Does what Delete does, and also deletes the agent folder when the workbench created it, with its configuration backups. Work that exists nowhere else is shown in the plan, and you confirm it.';
		menuGroup: #Removal;
		planner: GtLDeleteWithAgentFolderPlanner;
		beShowingItsPlan;
		beDestructive;
		beJournalingInParent;
		yourself
]

{ #category : 'kinds' }
GtLOperationKind class >> interruptImage [
	<gtLWorkbenchOperationKind: 45>
	^ (self
		key: #interruptImage
		label: 'Interrupt the busy process'
		states: #(#unresponsive))
		description: 'Asks an image that does not answer to suspend the process that keeps it busy. The image answers again with its memory intact, and holds that process until you resume or terminate it.';
		menuGroup: #Processes;
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLInterruptImagePlanner;
		yourself
]

{ #category : 'instance creation' }
GtLOperationKind class >> key: aSymbol label: aString states: anArray [
	^ self new
		setKey: aSymbol
		label: aString
		states: anArray
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> killImage [
	<gtLWorkbenchOperationKind: 50>
	^ (self
		key: #killImage
		label: 'Kill image'
		states: #(#running #adopted #starting #startupFailed #unresponsive #descriptorProblem))
		description: 'Ends the image''s processes at once, without saving and without the hooks that run before a stop. Use it when Stop image cannot; the own work Epicea had written is kept for the next start.';
		menuGroup: #Stop;
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLKillImagePlanner;
		beDestructive;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> newConversation [
	<gtLWorkbenchOperationKind: 70>
	^ (self
		key: #newConversation
		label: 'New conversation'
		states: #(#running #adopted))
		description: 'Starts the agent on a new conversation in the running image. The Chat''s composer sends a prompt with it; from a menu the prompt is empty.';
		menuGroup: #Agent;
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsNoLiveAgentRun;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch newConversationWith: '' ];
		planner: GtLNewConversationPlanner;
		beAgentLaunch;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> openAGtWindow [
	"In the Actions menu, not the header: a running image's header is full. The run mode adds what shows in the new world (the ACP tab)."

	<gtLWorkbenchOperationKind: 95>
	^ (self
		key: #openAGtWindow
		label: 'Open a GT window'
		states: #(#running #adopted))
		description: 'Opens one GT window in the running image, marked with this work session''s title and colour. When the agent runs through ACP, the window shows its tab.';
		menuGroup: #Worlds;
		needs: (GtLOperationCondition
				needsWindowedVmHinting: 'stop it and use Start with a GT window');
		planner: GtLOpenAGtWindowPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> openFolder [
	<gtLWorkbenchOperationKind: 165>
	^ (self
		key: #openFolder
		label: 'Open folder'
		states: #(#descriptorProblem))
		description: 'Opens the session folder, so that a session.json the workbench cannot read can be repaired by hand. It changes nothing.';
		menuGroup: #Problems;
		planner: GtLOpenFolderPlanner;
		userAction: [ :aWorkSession :anElement | 
			| anOperation |
			anOperation := aWorkSession submitOperation: #openFolder.
			anElement phlow spawnObject: aWorkSession directory.
			anOperation ];
		beHeaderAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> reallocatePorts [
	<gtLWorkbenchOperationKind: 60>
	^ (self
		key: #reallocatePorts
		label: 'Reallocate ports'
		states: #(#conflict))
		description: 'Gives the services of this work session new free ports, when a process the workbench does not know holds one of them. Its Undo puts the earlier ports back.';
		menuGroup: #Installation;
		planner: GtLReallocatePortsPlanner;
		yourself
]

{ #category : 'kinds' }
GtLOperationKind class >> refreshConfiguration [
	<gtLWorkbenchOperationKind: 115>
	^ (self
		key: #refreshConfiguration
		label: 'Refresh configuration'
		states: #(#running #adopted #stopped #startupFailed #unresponsive #imageDownAgentAlive))
		description: 'Renders the agent configuration again, reading the instructions and skill pages anew. A running image that answers writes it into the agent folder at once; any other writes it at its next start.';
		menuGroup: #Agent;
		needs: GtLOperationCondition needsAgent;
		planner: GtLRefreshConfigurationPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> refreshImage [
	<gtLWorkbenchOperationKind: 140>
	^ (self
		key: #refreshImage
		label: 'Refresh image'
		states: #(#stopped))
		description: 'Replaces the stopped image with a new one from its image source and carries this work session''s own work into it. Nothing is removed before the new image exists, and the image stays stopped.';
		menuGroup: #Installation;
		needs: GtLOperationCondition needsOwnedImage;
		planner: GtLRefreshImagePlanner;
		beShowingItsPlan;
		beReplacingTheImage;
		yourself
]

{ #category : 'accessing' }
GtLOperationKind class >> registeredPragmas [
	^ ((Pragma allNamed: #gtLWorkbenchOperationKind: in: self class)
		asSortedCollection: [ :a :b | 
			(a argumentAt: 1) < (b argumentAt: 1)
				or: [ (a argumentAt: 1) = (b argumentAt: 1)
						and: [ a methodSelector <= b methodSelector ] ] ]) asArray
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> rename [
	"Not offered by the UI: a script renames a work session (GtLWorkSession>>#rename:), in any state, unless its session.json is read-only, where the new title could not be written."

	<gtLWorkbenchOperationKind: 175>
	^ (self
		key: #rename
		label: 'Rename'
		states: (GtLWorkSessionState all collect: [ :each | each key ]))
		description: 'Gives the work session a new title, which the list, the header and the image''s worlds show. A script asks for it; no menu offers it.';
		needs: GtLOperationCondition needsWritableDescriptor;
		planner: GtLRenameWorkSessionPlanner;
		beWithoutMenuItem;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> resumeAfterSelfUpdate [
	"In the Actions menu, not the header: an adopted image's header is full."

	<gtLWorkbenchOperationKind: 97>
	^ (self
		key: #resumeAfterSelfUpdate
		label: 'Resume after a self-update'
		states: #(#adopted))
		description: 'Takes up again an image that restarted itself after updating its code. The lifecycle hooks then do what they do after such a restart.';
		menuGroup: #Agent;
		planner: GtLResumeAfterSelfUpdatePlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> resumeHeldProcesses [
	"Not in a menu: the buttons of the image processes' view offer it (GtLWorkSession>>#newHeldProcessesButton:tooltip:action:); it needs a live image, and its planner refuses it while the image holds no process."

	<gtLWorkbenchOperationKind: 47>
	^ (self
		key: #resumeHeldProcesses
		label: 'Resume held processes'
		states: (GtLWorkSessionState all collect: [ :each | each key ]))
		description: 'Lets the processes the image holds run again: the one its watchdog interrupted and the restored ones it suspended. The image may stop answering again.';
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLResumeHeldProcessesPlanner;
		beWithoutMenuItem;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> retry [
	<gtLWorkbenchOperationKind: 32>
	^ (self
		key: #retry
		label: 'Retry'
		states: #(#incomplete))
		description: 'Takes up a work session whose creation failed: it brings in the conversation it had not brought in yet, provisions the installation and starts the image. The agent does not start.';
		menuGroup: #Start;
		planner: GtLRetryPlanner;
		beHeaderAction;
		beImageStart;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> shutdown [
	<gtLWorkbenchOperationKind: 37>
	^ (self
		key: #shutdown
		label: 'Shut down'
		states: #(#running #adopted #starting #startupFailed #unresponsive #imageDownAgentAlive))
		description: 'Stops the agent''s run, then the image as Stop image does. It also ends an image process the workbench lost track of.';
		menuGroup: #Stop;
		planner: GtLShutdownPlanner;
		beShowingItsPlan;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startAndContinue [
	<gtLWorkbenchOperationKind: 25>
	^ (self
		key: #startAndContinue
		label: 'Start and continue'
		states: #(#stopped))
		description: 'Starts the stopped image, then the agent again on the current conversation. Start image starts only the image.';
		menuGroup: #Start;
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsContinuableConversation;
		defaultArguments: [ :aWorkSession | GtLAgentLaunch continueConversationWith: '' ];
		planner: GtLStartAndContinuePlanner;
		beHeaderAction;
		beImageStart;
		beAgentLaunch;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startImage [
	<gtLWorkbenchOperationKind: 30>
	^ (self
		key: #startImage
		label: 'Start image'
		states: #(#stopped #imageDownAgentAlive))
		description: 'Starts the image with its MCP servers and its control channel, up to the point where the workbench talks to it. The agent does not start: Start and continue starts both.';
		menuGroup: #Start;
		needs: GtLOperationCondition needsFreeInstallation;
		planner: GtLStartImagePlanner;
		beHeaderAction;
		beImageStart;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startMcpServer [
	<gtLWorkbenchOperationKind: 100>
	^ (self
		key: #startMcpServer
		label: 'Start MCP server'
		states: #(#running #adopted))
		description: 'Starts one more MCP server in the running image, on a free port. The server becomes one of the work session''s services and starts with the image from then on.';
		menuGroup: #Installation;
		planner: GtLStartMcpServerPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> startWithAGtWindow [
	"A headless image cannot show a window later: it starts again with one, in the states of Start image."

	<gtLWorkbenchOperationKind: 31>
	^ (self
		key: #startWithAGtWindow
		label: 'Start with a GT window'
		states: #(#stopped #imageDownAgentAlive))
		description: 'Starts the headless image with a GT window, and it starts with one from then on. The agent does not start.';
		menuGroup: #Start;
		needs: GtLOperationCondition needsHeadlessVm;
		needs: GtLOperationCondition needsFreeInstallation;
		planner: GtLStartWithAGtWindowPlanner;
		beImageStart;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> stopAgent [
	<gtLWorkbenchOperationKind: 36>
	^ (self
		key: #stopAgent
		label: 'Stop agent'
		states: #(#running #adopted #imageDownAgentAlive))
		description: 'Stops the agent''s run, in its terminal or its ACP session. The image keeps running, and the conversation can be continued later.';
		menuGroup: #Stop;
		needs: GtLOperationCondition needsAgent;
		needs: GtLOperationCondition needsLiveAgentRun;
		planner: GtLStopAgentPlanner;
		beHeaderAction;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> stopAll [
	"An operation on the workbench target (GtLStopAll is its one behaviour), or beside an operation that holds it."

	<gtLWorkbenchOperationKind: 200>
	^ (self
		key: #stopAll
		label: 'Stop all'
		states: #())
		description: 'Cancels the running operation of every work session, then shuts down each live one. From the workbench menu the plan shows what each would lose, and you confirm it.';
		planner: GtLStopAllPlanner;
		beOnTheWorkbench;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> stopImage [
	<gtLWorkbenchOperationKind: 40>
	^ (self
		key: #stopImage
		label: 'Stop image'
		states: #(#running #adopted #starting #startupFailed #unresponsive #descriptorProblem))
		description: 'Saves and quits the image when it can; otherwise it quits without saving and keeps its own work for the next start. An agent that runs in a terminal keeps running: Shut down stops both.';
		menuGroup: #Stop;
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLStopImagePlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> stopWithoutSaving [
	<gtLWorkbenchOperationKind: 41>
	^ (self
		key: #stopWithoutSaving
		label: 'Stop without saving'
		states: #(#running #adopted #starting #startupFailed #unresponsive #descriptorProblem))
		description: 'Quits the image without saving it. Its own work since its latest start is kept for the next start; anything else changed since its latest save is lost.';
		menuGroup: #Stop;
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLStopWithoutSavingPlanner;
		beShowingItsPlan;
		yourself
]

{ #category : 'kinds' }
GtLOperationKind class >> suspendRestoredProcesses [
	<gtLWorkbenchOperationKind: 46>
	^ (self
		key: #suspendRestoredProcesses
		label: 'Suspend the restored processes'
		states: #(#running))
		description: 'Suspends the processes the saved image brought back, which were running evaluated code when it was saved. Nothing is lost: the image holds them until you resume or terminate them.';
		menuGroup: #Processes;
		needs: GtLOperationCondition needsLiveImage;
		needs: GtLOperationCondition needsRunningRestoredProcess;
		planner: GtLSuspendRestoredProcessesPlanner;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> terminateHeldProcesses [
	"Not in a menu, as resumeHeldProcesses."

	<gtLWorkbenchOperationKind: 48>
	^ (self
		key: #terminateHeldProcesses
		label: 'Terminate held processes'
		states: (GtLWorkSessionState all collect: [ :each | each key ]))
		description: 'Terminates the processes the image holds: the one its watchdog interrupted and the restored ones it suspended. The image keeps running.';
		needs: GtLOperationCondition needsLiveImage;
		planner: GtLTerminateHeldProcessesPlanner;
		beWithoutMenuItem;
		yourself
]

{ #category : 'built-in kinds' }
GtLOperationKind class >> updateImage [
	<gtLWorkbenchOperationKind: 150>
	^ (self
		key: #updateImage
		label: 'Update image'
		states: #(#stopped))
		description: 'Replaces the stopped image with a new one from its image source, carries this work session''s own work into it, and starts it. The old image is gone once the new one is in place.';
		menuGroup: #Installation;
		needs: GtLOperationCondition needsOwnedImage;
		planner: GtLUpdateImagePlanner;
		beShowingItsPlan;
		beReplacingTheImage;
		beImageStart;
		yourself
]

{ #category : 'initialization' }
GtLOperationKind >> beAgentLaunch [
	"I start the agent (a GtLAgentLaunch is my argument): my menu items and header button say where it runs, and offer the other run modes too (GtLWorkSession>>#menuItems)."

	launchesTheAgent := true
]

{ #category : 'initialization' }
GtLOperationKind >> beDestructive [
	isDestructive := true
]

{ #category : 'building' }
GtLOperationKind >> beHeaderAction [
	"The work session tool's header shows my menu item as a button while I am allowed, with the label my menu item has."

	isHeaderAction := true
]

{ #category : 'building' }
GtLOperationKind >> beImageStart [
	startsImage := true
]

{ #category : 'initialization' }
GtLOperationKind >> beJournalingInParent [
	"My operations make or remove their work session's folder (Create, the Deletes), so they journal in the parent's journal: the workbench target's."

	journalsInParent := true

]

{ #category : 'initialization' }
GtLOperationKind >> beOnTheWorkbench [
	"A kind of the workbench target, not of a work session: no state of a work session gates it; its planner's gate is the workbench's (GtLWorkbenchPlanner), and the operation environment finds its planner here (GtLWorkbench>>#workbenchPlannerAt:)."

	isOnTheWorkbench := true
]

{ #category : 'initialization' }
GtLOperationKind >> beReplacingTheImage [
	replacesTheImage := true
]

{ #category : 'building' }
GtLOperationKind >> beShowingItsPlan [
	showsItsPlan := true
]

{ #category : 'initialization' }
GtLOperationKind >> beWithoutMenuItem [
	"A kind neither the Actions nor the Lifecycle menu offers: a view of its own does (the buttons of the held processes), or only a script (Rename)."

	hasMenuItem := false
]

{ #category : 'gate' }
GtLOperationKind >> conditions [
	^ conditions
]

{ #category : 'arguments' }
GtLOperationKind >> defaultArguments: aBlock [
	"A kind that takes arguments (a prompt) answers its default arguments for a work session: [ :aWorkSession | ... ]."

	defaultArguments := aBlock
]

{ #category : 'arguments' }
GtLOperationKind >> defaultArgumentsFor: aWorkSession [
	^ defaultArguments ifNotNil: [ :aBlock | aBlock value: aWorkSession ]
]

{ #category : 'accessing' }
GtLOperationKind >> description [
	"What I do for a person, in two or three sentences: the preview of my menu item, its Help and my views say it; the workbench MCP tools that submit me say my first sentence (leadSentence)."

	^ description
]

{ #category : 'building' }
GtLOperationKind >> description: aString [
	description := aString
]

{ #category : 'gate' }
GtLOperationKind >> gateText [
	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: self statesText.
			conditions
				ifNotEmpty: [ aStream
						nextPutAll: '; needs ';
						nextPutAll: (', ' join: (conditions collect: [ :each | each label ])) ] ]
]

{ #category : 'views' }
GtLOperationKind >> gtKindFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Kind';
		priority: 5;
		question: 'What does this kind do for a person, which states and conditions allow it, which planner plans it, and how is it offered and run?';
		items: [ {'Key' -> key.
				'Label' -> label.
				'Description' -> description.
				'Allowed in' -> self statesText.
				'Needs' -> conditions.
				'Planner' -> plannerClass.
				'Destructive (a person confirms its plan)' -> self isDestructive.
				'Starts the image' -> self startsImage.
				'Replaces the image' -> self replacesTheImage.
				'On the workbench, not a work session' -> self isOnTheWorkbench.
				'Journals in the parent journal' -> self journalsInParent.
				'Has a menu item' -> self hasMenuItem.
				'Menu group' -> menuGroup.
				'Header button' -> self isHeaderAction.
				'Shows its plan' -> self showsItsPlan} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 240;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'testing' }
GtLOperationKind >> hasMenuItem [
	^ hasMenuItem ~~ false
]

{ #category : 'accessing' }
GtLOperationKind >> hasUserAction [
	^ userAction notNil
]

{ #category : 'testing' }
GtLOperationKind >> isAllowedIn: aState [
	^ stateKeys includes: aState key
]

{ #category : 'testing' }
GtLOperationKind >> isDestructive [
	"A destructive kind is confirmed by showing its plan before it runs."

	^ isDestructive == true
]

{ #category : 'testing' }
GtLOperationKind >> isHeaderAction [
	^ isHeaderAction
]

{ #category : 'testing' }
GtLOperationKind >> isOnTheWorkbench [
	^ isOnTheWorkbench == true
]

{ #category : 'testing' }
GtLOperationKind >> isReadOnly [
	"A kind whose planner changes nothing: it is judged on the state its work session is in under the operation that holds it, and its plan is admitted while that operation runs."

	^ plannerClass notNil and: [ plannerClass isReadOnly ]
]

{ #category : 'testing' }
GtLOperationKind >> journalsInParent [
	^ journalsInParent == true

]

{ #category : 'accessing' }
GtLOperationKind >> key [
	^ key
]

{ #category : 'accessing' }
GtLOperationKind >> label [
	^ label
]

{ #category : 'printing' }
GtLOperationKind >> labelOfArguments: theArguments [
	"My label for the operation of theArguments: a start says where it starts the agent (labelOfLaunch:), a change of where the agent runs says to where: Change where the agent runs to ACP."

	launchesTheAgent == true ifTrue: [ ^ self labelOfLaunch: theArguments ].
	(key = #changeRunMode and: [ theArguments notNil ])
		ifTrue: [ ^ label , ' to '
				, ([ (GtLAgentRunMode formChoiceClassAt: theArguments asSymbol) formLabel ]
						on: Error
						do: [ :anError | anError return: theArguments asString ]) ].
	^ label
]

{ #category : 'accessing' }
GtLOperationKind >> labelOfLaunch: anAgentLaunch [
	"A start that names its run mode says where: Start and continue through ACP."

	^ (launchesTheAgent
		and: [ anAgentLaunch notNil and: [ anAgentLaunch runModeChoice notNil ] ])
		ifTrue: [ label , ' ' , (GtLAgentRunMode runsInPhraseOf: anAgentLaunch runModeChoice) ]
		ifFalse: [ label ]
]

{ #category : 'testing' }
GtLOperationKind >> launchesTheAgent [
	^ launchesTheAgent == true
]

{ #category : 'accessing' }
GtLOperationKind >> leadSentence [
	"The first sentence of my description: what I do, true wherever I am submitted from. The sentences after it are written for a person at a menu."

	^ self sentences
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theSentences | theSentences first ]
]

{ #category : 'accessing' }
GtLOperationKind >> menuGroup [
	"The group of the work session's menus I am offered in, such as #Start or #Agent; nil puts me in the group Other of the Actions menu. The group names its menu (GtLWorkSessionMenuItem class>>#menuGroups)."

	^ menuGroup
]

{ #category : 'building' }
GtLOperationKind >> menuGroup: aSymbol [
	menuGroup := aSymbol
]

{ #category : 'gate' }
GtLOperationKind >> needs: aCondition [
	conditions add: aCondition
]

{ #category : 'user action' }
GtLOperationKind >> performOn: aWorkSession from: anElement [
	^ userAction
		ifNil: [ aWorkSession submitOperation: key ]
		ifNotNil: [ :aBlock | aBlock value: aWorkSession value: anElement ]
]

{ #category : 'building' }
GtLOperationKind >> planner: aPlannerClass [
	"The one way a kind names its typed planner. A work session's kind names a subclass of GtLWorkSessionPlanner: an operation of the kind is planned by a new instance from the operation's facts, for the operation's arguments (GtLWorkSessionOperation>>#addStepsOf:for:). A kind of the workbench target (beOnTheWorkbench) names a subclass of GtLWorkbenchPlanner, which plans on that target. The kind keeps its key, label, states, flags and the API selector that submits it."

	plannerClass := aPlannerClass
]

{ #category : 'accessing' }
GtLOperationKind >> plannerClass [
	"The typed planner that plans my operations (planner:)."

	^ plannerClass
]

{ #category : 'printing' }
GtLOperationKind >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ' (';
		nextPutAll: self gateText;
		nextPutAll: ')'
]

{ #category : 'gate' }
GtLOperationKind >> refusalReasonIn: aStatus [
	^ self refusalReasonIn: aStatus inTheMenuItemsRow: false
]

{ #category : 'gate' }
GtLOperationKind >> refusalReasonIn: aStatus inTheMenuItemsRow: aBoolean [
	"The conditions that hold whatever the state (GtLOperationCondition>>#precedesTheState) come first: a work session without an agent says so in every state. In a row of the Menu items view (aBoolean), beside my label and the badge that shows the state, both are left out: needs Incomplete. A read-only kind is judged on the state under the operation that holds the work session."

	(self isReadOnly and: [ aStatus isBusy ])
		ifTrue: [ ^ self
				refusalReasonIn: aStatus withoutBusyOperation
				inTheMenuItemsRow: aBoolean ].
	(self
		refusingConditionAmong: (conditions select: [ :each | each precedesTheState ])
		in: aStatus) ifNotNil: [ :aCondition | ^ aCondition refusalReasonIn: aStatus ].
	(self isAllowedIn: aStatus state)
		ifFalse: [ ^ aBoolean
				ifTrue: [ 'needs ' , self statesText ]
				ifFalse: [ label , ' needs ' , self statesText , ' (now ' , aStatus label , ')' ] ].
	^ (self refusingConditionAmong: conditions in: aStatus)
		ifNotNil: [ :aCondition | aCondition refusalReasonIn: aStatus ]
]

{ #category : 'private' }
GtLOperationKind >> refusingConditionAmong: theConditions in: aStatus [
	^ theConditions
		detect: [ :each | (each refusalReasonIn: aStatus) notNil ]
		ifNone: [ nil ]
]

{ #category : 'testing' }
GtLOperationKind >> replacesTheImage [
	"A kind that replaces the image (Refresh, Update): once a later one swapped in a newer image, an Undo of an earlier one is refused."

	^ replacesTheImage == true
]

{ #category : 'accessing' }
GtLOperationKind >> sentences [
	"My description cut into its sentences: after each full stop that ends it or that a space and a capital follow."

	| theSentences aStart aSize |
	description ifNil: [ ^ #() ].
	theSentences := OrderedCollection new.
	aStart := 1.
	aSize := description size.
	1
		to: aSize
		do: [ :anIndex | 
			((description at: anIndex) = $.
				and: [ anIndex = aSize
						or: [ anIndex + 2 <= aSize
								and: [ (description at: anIndex + 1) = Character space
										and: [ (description at: anIndex + 2) isUppercase ] ] ] ])
				ifTrue: [ theSentences add: (description copyFrom: aStart to: anIndex) trimBoth.
					aStart := anIndex + 2 ] ].
	aStart <= aSize
		ifTrue: [ theSentences add: (description copyFrom: aStart to: aSize) trimBoth ].
	^ theSentences asArray
]

{ #category : 'initialization' }
GtLOperationKind >> setKey: aSymbol label: aString states: anArray [
	key := aSymbol.
	label := aString.
	stateKeys := anArray.
	conditions := OrderedCollection new.
	isHeaderAction := false.
	startsImage := false
]

{ #category : 'refusal' }
GtLOperationKind >> shortRefusalReasonIn: aStatus [
	"refusalReasonIn: in a few words: the one state it needs, or for a kind several states allow the state it is refused in (GtLWorkSessionState>>#shortLabel, #notWhileText); else what a condition misses."

	(self
		refusingConditionAmong: (conditions select: [ :each | each precedesTheState ])
		in: aStatus) ifNotNil: [ :aCondition | ^ aCondition shortRefusalIn: aStatus ].
	(self isAllowedIn: aStatus state)
		ifFalse: [ ^ stateKeys size = 1
				ifTrue: [ 'needs '
						, (GtLWorkSessionState all detect: [ :each | each key = stateKeys anyOne ])
								shortLabel ]
				ifFalse: [ aStatus state notWhileText ] ].
	^ (self refusingConditionAmong: conditions in: aStatus)
		ifNotNil: [ :aCondition | aCondition shortRefusalIn: aStatus ]
]

{ #category : 'testing' }
GtLOperationKind >> showsItsPlan [
	"Its menu item is a submenu with the plan, where the user runs it or inspects it first, as GT previews a refactoring."

	^ showsItsPlan == true
]

{ #category : 'testing' }
GtLOperationKind >> startsImage [
	^ startsImage
]

{ #category : 'accessing' }
GtLOperationKind >> stateKeys [
	^ stateKeys
]

{ #category : 'accessing' }
GtLOperationKind >> statesText [
	"The labels of the states that allow me, as a person reads them: 'Stopped, Incomplete or Descriptor problem', or any state; a kind that no state allows, such as Create, needs a new work session, and a kind of the workbench target needs the workbench."

	| theLabels |
	self isOnTheWorkbench ifTrue: [ ^ 'the workbench' ].
	stateKeys isEmpty ifTrue: [ ^ 'a new work session' ].
	stateKeys size = GtLWorkSessionState all size ifTrue: [ ^ 'any state' ].
	theLabels := stateKeys
			collect: [ :aKey | (GtLWorkSessionState all detect: [ :each | each key = aKey ]) label ].
	theLabels size = 1 ifTrue: [ ^ theLabels first ].
	^ (', ' join: theLabels allButLast) , ' or ' , theLabels last
]

{ #category : 'arguments' }
GtLOperationKind >> takesArguments [
	^ defaultArguments notNil
]

{ #category : 'user action' }
GtLOperationKind >> userAction: aBlock [
	"What the toolbar does for this kind when it does more than submit it: [ :aWorkSession :anElement | ... ], anElement being the button."

	userAction := aBlock
]
