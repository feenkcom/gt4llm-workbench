"
I test Refresh image and Update image, which give a stopped work session a new image without losing its own work and without leaving it without an image.

The image source provisions the new image in `image.new`; the swap then moves the kept parts (for plain GT, `pharo-local/iceberg` and `pharo-local/ombu-sessions`) from the old image into it and the old image to trash ({{gtClass:GtLImageRefresh}}, {{gtClass:GtLRefreshImagePlanner}}). The examples run on a memory workbench with fakes; those about git run the real git in temporary repositories. They cover:
- the kept parts: an uncommitted file, a session branch and the Epicea sessions survive the swap, also for a copy, which leaves them out of what it copies ({{gtMethod:GtLWorkbenchRefreshExamples>>#refreshKeepsUncommittedWorkInTheKeptParts}})
- the repositories it does not keep: git reads them on fresh state (read when the step runs), and work that exists nowhere else refuses the refresh ({{gtClass:GtLRepositoryWork}})
- the guards refuse an installation that is not the work session's own, one that holds the agent folder and one that a VM started by hand runs ({{gtMethod:GtLWorkbenchRefreshExamples>>#refreshOfAnInstallationNoLongerOwnedFailsItsGuard}})
- failures keep the old image: a missing source or a failed provisioning leaves it Stopped, and a cut after the old image went to trash keeps the kept parts ({{gtMethod:GtLWorkbenchRefreshExamples>>#failedRefreshLeavesTheOldImageStopped}})
- the new image records the commits of the repositories it keeps, for a copy and for a local build ({{gtMethod:GtLWorkbenchRefreshExamples>>#refreshOfACopyRecordsTheCommitOfTheRepositoriesItKeeps}})
- one Create, not a refresh: a release whose unpack fails is Incomplete, not Stopped ({{gtMethod:GtLWorkbenchRefreshExamples>>#interruptedReleaseUnpackIsIncomplete}})

{{gtExample:GtLWorkbenchRefreshExamples>>#failedRefreshLeavesTheOldImageStopped|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchRefreshExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> aKeptPharoLocalReadsTheRepositoriesOfTheImageItComesFrom [
	"A Refresh that keeps the whole pharo-local folder keeps the git repositories inside it: the version of the new image reads them in the image they come from."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 a Refresh records the commit of the repositories it keeps, also when it keeps a folder that holds them'>
	| aRoot anOld aGit aVersion |
	aRoot := FileSystem memory root.
	anOld := aRoot / 'gt-1'.
	aGit := (anOld / 'pharo-local' / 'iceberg' / 'feenkcom' / 'gtoolkit' / '.git')
			ensureCreateDirectory.
	aGit / 'HEAD'
		writeStreamDo: [ :aStream | aStream nextPutAll: '0123456789abcdef0123456789abcdef01234567' ].
	aVersion := (GtLInstallationVersion
			of: (aRoot / 'gt-1.new') ensureCreateDirectory)
			readKept: #('pharo-local') from: anOld;
			yourself.
	self assert: aVersion commit equals: '0123456789abcdef0123456789abcdef01234567'.
	^ aVersion
]

{ #category : 'fixtures' }
GtLWorkbenchRefreshExamples >> assertTheGuardOf: anOperation failed: aText keeping: aWorkSession [
	"The first step refused on fresh state: nothing of the old image was removed and no image.new is left."

	self assert: anOperation isFailed.
	self
		assert: anOperation failedStep label
		equals: 'Check the image can be replaced'.
	self
		assert: (anOperation reason includesSubstring: aText)
		description: [ anOperation reason ].
	self
		assert: (aWorkSession directory / 'image' / 'GlamorousToolkit.image') exists.
	self assert: (aWorkSession directory / 'image.new') exists not.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchRefreshExamples >> copies [
	^ GtLWorkbenchAgentImageSourceExamples new
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> failedRefreshLeavesTheOldImageStopped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-14 the image source provisions image.new; a provisioning that fails removes image.new, and the old image, still named by the descriptor, stays Stopped'>
	| aWorkbench aWorkSession anImage anOperation aDescriptor |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self stoppedReleaseIn: aWorkbench.
	anImage := aWorkSession installation directory / 'GlamorousToolkit.image'.
	anImage
		writeStreamDo: [ :aStream | aStream nextPutAll: 'the saved agent image' ].
	aWorkbench system host processes longBehavior: #fails.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Unpack release'.
	self assert: (aWorkSession directory / 'image.new') exists not.
	self assert: anImage contents equals: 'the saved agent image'.
	self
		assert: aWorkSession installation directory
		equals: aWorkSession directory / 'image'.
	aDescriptor := GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory.
	self
		assert: (aDescriptor installation at: 'path')
		equals: aWorkSession installation directory fullName.
	self assert: (aDescriptor installation at: 'provisioning') equals: 'done'.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> gitWorkThatRefreshWouldLoseInRealRepositories [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/request-1.10 real git in a temp folder, the Create before it on the fakes; a commit on a detached HEAD, a repository without upstream, a stash and a failed git call are work (refuse), a clean pushed clone is not'>
	| aRoot aProcessService aWorkbench aCreate aRefresh git anOrigin aClone theAnswers |
	aRoot := (FileLocator temp / ('gtl-git-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	aProcessService := GtLHost current processes.
	git := [ :aFolder :theArguments | 
		| aResult |
		aResult := aProcessService
				runShort: (GtLCommand
						executable: aProcessService gitExecutable
						arguments: {'-C'.
								aFolder fullName.
								'-c'.
								'user.email=examples@localhost'.
								'-c'.
								'user.name=examples'.
								'-c'.
								'commit.gpgsign=false'} , theArguments).
		self assert: aResult isSuccess description: [ aResult errorOutput ].
		aResult ].
	[ aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aCreate := aWorkbench create: (self copies memoryCopyRequestIn: aWorkbench).
	self assert: aCreate isDone description: [ aCreate summary ].
	aRefresh := GtLImageRefresh workSession: aCreate workSession.
	aWorkbench system host: GtLHost current.
	anOrigin := (aRoot / 'origin.git') ensureCreateDirectory.
	git value: anOrigin value: #('init' '--bare' '-q').
	aClone := (aRoot / 'clone') ensureCreateDirectory.
	git value: aClone value: #('init' '-q').
	aClone / 'a.txt' writeStreamDo: [ :s | s nextPutAll: 'a' ].
	git value: aClone value: #('add' 'a.txt').
	git value: aClone value: #('commit' '-q' '-m' 'A').
	theAnswers := OrderedCollection new.
	theAnswers add: 'no upstream' -> (aRefresh workInRepository: aClone).
	git
		value: aClone
		value: {'remote'.
				'add'.
				'origin'.
				anOrigin fullName}.
	git value: aClone value: #('push' '-q' 'origin' 'HEAD:refs/heads/main').
	git value: aClone value: #('fetch' '-q' 'origin').
	theAnswers add: 'pushed' -> (aRefresh workInRepository: aClone).
	git value: aClone value: #('checkout' '-q' '--detach').
	aClone / 'b.txt' writeStreamDo: [ :s | s nextPutAll: 'b' ].
	git value: aClone value: #('add' 'b.txt').
	git value: aClone value: #('commit' '-q' '-m' 'B').
	theAnswers add: 'detached commit' -> (aRefresh workInRepository: aClone).
	git value: aClone value: #('reset' '-q' '--hard' 'origin/main').
	aClone / 'a.txt' writeStreamDo: [ :s | s nextPutAll: 'changed' ].
	git value: aClone value: #('stash' '-q').
	theAnswers add: 'stash' -> (aRefresh workInRepository: aClone).
	theAnswers
		add: 'not a repository'
				-> ((aRefresh workInRepository: (aRoot / 'plain') ensureCreateDirectory)
						copyUpTo: $:) ] ensure: [ aRoot ensureDeleteAll ].
	self
		assert: theAnswers asArray
		equals: {'no upstream' -> 'has 1 commits on no remote'.
				'pushed' -> nil.
				'detached commit' -> 'has 1 commits on no remote'.
				'stash' -> 'has stashed changes'.
				'not a repository' -> 'cannot be checked by git (exit 128'}.
	^ theAnswers
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> interruptedReleaseUnpackIsIncomplete [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-13 the core writes provisioning before the image source''s steps and provisioned after its last one; an unpack that fails after it wrote a startable-looking image is Incomplete, not Stopped'>
	| aWorkbench anOperation aWorkSession aDescriptor |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench system host processes longBehavior: #fails.
	anOperation := aWorkbench
			create: ((GtLWorkSessionRequest
					workbench: aWorkbench
					profile: GtLWorkbenchProfile releaseWithClaudeInTerminal)
					title: 'Unpack fails';
					yourself).
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Unpack release'.
	aWorkSession := anOperation workSession.
	self assert: aWorkSession installation imageFile notNil.
	self assert: (aWorkSession installation vmExecutableOn: GtLHost macOS) exists.
	self assert: (aWorkSession installation isCompleteOn: GtLHost macOS) not.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	aDescriptor := GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory.
	self assert: (aDescriptor installation at: 'provisioning') equals: 'started'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> refreshInterruptedAfterTheOldImageWentToTrashKeepsTheKeptParts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-14 a refresh has a commit point (the descriptor write that names the new image); a workbench image that dies after the old image went to trash and before the commit leaves an entry the next activation rolls back: the old image with its kept parts is back, image.new is dropped'>
	| aWorkbench aWorkSession aRepository aRefresh anOperation aTrash aNext aRow |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	aRepository := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit'.
	aRepository / 'Uncommitted.st'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'work of the session' ].
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory
			/ 'dying-image'.
	anOperation := GtLExampleStepsPlanner
			operationOf: #refreshImage
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Begin provisioning image.new'
					do: [ :aStep | 
						(GtLImageRefresh workSession: aWorkSession step: aStep)
							beginProvisioningIn: aStep ].
				aWorkSession spec imageSource
					addProvisioningActionsTo: aPlanner plan
					from: aPlanner facts
					planner: GtLRefreshImagePlanner new.
				aPlanner
					addStep: 'Swap until the workbench image dies'
					do: [ :aStep | 
						aRefresh := GtLImageRefresh workSession: aWorkSession step: aStep.
						aRefresh dropKeptPartsOfTheNewImage.
						aRefresh moveOldImageTo: aTrash ] ].
	self assert: anOperation prepareToSubmit isNil.
	anOperation run.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (aTrash / 'pharo-local' / 'iceberg' / 'feenkcom' / 'gtoolkit' / 'Uncommitted.st')
				exists.
	self assert: (aWorkSession directory / 'image') exists not.
	aWorkbench monitor stop.
	aWorkbench lease release.
	aNext := GtLWorkbench root: aWorkbench layout root system: aWorkbench system.
	[ aNext activate ] ensure: [ aNext monitor stop ].
	self
		assert: aNext monitor errors isEmpty
		description: [ aNext monitor errors printString ].
	self assert: aTrash exists not.
	self
		assert: (aRepository / 'Uncommitted.st') contents
		equals: 'work of the session'.
	self assert: (aWorkSession directory / 'image.new') exists not.
	self
		assert: (aWorkSession directory / 'image' / GtLTrashEntry markerName) exists not.
	aRow := aNext workSessions detect: [ :each | each name = aWorkSession name ].
	self assert: (aRow installation isCompleteOn: GtLHost macOS).
	self
		assert: aRow installation directory
		equals: aWorkSession directory / 'image'.
	^ aNext
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> refreshKeepsUncommittedWorkInTheKeptParts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/request-1.10 Refresh moves the parts kept on refresh (plain GT: pharo-local/iceberg, pharo-local/ombu-sessions) from the old image into the new one: an uncommitted file, a session branch and the Epicea sessions survive'>
	| aWorkbench aWorkSession aRepository anOmbu anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	aRepository := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit'.
	aRepository / 'Uncommitted.st'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'work of the session' ].
	aRepository / '.git' / 'refs' / 'heads' / 'session-branch'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'f00d' ].
	anOmbu := (aWorkSession installation directory / 'pharo-local'
			/ 'ombu-sessions') ensureCreateDirectory / 'session.ombu'.
	anOmbu
		writeStreamDo: [ :aStream | aStream nextPutAll: 'changes of the session' ].
	self
		assert: aWorkSession spec imageSource keptOnRefresh asArray
		equals: #('pharo-local/iceberg' 'pharo-local/ombu-sessions').
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (aWorkSession installation directory / 'GlamorousToolkit.changes') contents
		equals: 'changes of the source image, updated'.
	self
		assert: (aRepository / 'Uncommitted.st') contents
		equals: 'work of the session'.
	self
		assert: (aRepository / '.git' / 'refs' / 'heads' / 'session-branch') exists.
	self assert: anOmbu contents equals: 'changes of the session'.
	self
		assert: ((anOperation steps detect: [ :each | each label = 'Swap in the new image' ])
				message
				includesSubstring: 'kept pharo-local/iceberg, pharo-local/ombu-sessions').
	self assert: aWorkbench layout trashDirectory children isEmpty.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> refreshOfACopyCopiesNotThePartsItKeeps [
	"The swap of a Refresh moves the parts kept on refresh from the old image into image.new. Its copy of the installation leaves them out: copying the source's git repositories only to delete them in the swap would cost the time of their size twice."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 the copy of a Refresh leaves out the parts kept on refresh that the old image holds; the swap moves them in, and the copy plan says how many it left out'>
	| aWorkbench aWorkSession aRepository anOperation aPlanStep theCopied |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	aRepository := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit'.
	aRepository / 'Uncommitted.st'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'work of the session' ].
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	aPlanStep := anOperation steps detect: [ :each | each label = 'Plan the copy' ].
	self
		assert: (aPlanStep message endsWith: ', 1 kept from the image it replaces')
		description: [ aPlanStep message ].
	theCopied := (aPlanStep outputs at: 'entries')
			collect: [ :each | each at: 'relativePath' ].
	self assert: (theCopied includes: 'pharo-local/lepiter').
	self
		assert: (theCopied
				anySatisfy: [ :each | 
					each = 'pharo-local/iceberg'
						or: [ 'pharo-local/iceberg' beginsWith: each , '/' ] ]) not
		description: [ theCopied printString ].
	self
		assert: (aRepository / 'Uncommitted.st') contents
		equals: 'work of the session'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> refreshOfACopyRecordsTheCommitOfTheRepositoriesItKeeps [
	"The copy of a Refresh leaves out the git repositories it keeps from the image it replaces, so image.new holds none until the swap moves them in: the version is read where they are. The installation records the commit of the session's own feenkcom/gtoolkit and the count of its repositories."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 a Refresh of a copy records the commit and the repositories of the image it keeps them from'>
	| aWorkbench aWorkSession aHead anOperation aRecordStep |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	aHead := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit' / '.git' / 'HEAD'.
	aHead
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: '0123456789abcdef0123456789abcdef01234567' ].
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	aRecordStep := anOperation steps
			detect: [ :each | each label = 'Record version' ].
	self
		assert: (aRecordStep message endsWith: ', gtoolkit 0123456789ab, 3 repositories')
		description: [ aRecordStep message ].
	self
		assert: aWorkSession installation commit
		equals: '0123456789abcdef0123456789abcdef01234567'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> refreshOfALocalBuildRecordsTheCommitOfTheRepositoriesItKeeps [
	"A Refresh of a local build builds a new image with repositories of its own, and the swap replaces them with the session's: the version records the commit of the session's own feenkcom/gtoolkit, not the one of the build's repositories it deletes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 a Refresh of a local build records the commit and the repositories of the image it keeps them from'>
	| aSources aWorkbench aWorkSession aHead anOperation aRecordStep |
	aSources := GtLWorkbenchAgentImageSourceExamples new.
	aWorkbench := aSources memoryWorkbenchWithInstaller: #builds.
	anOperation := aWorkbench create: (aSources localBuildRequestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self assert: aWorkSession shutdown isDone.
	aHead := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit' / '.git' / 'HEAD'.
	aHead
		ensureDelete;
		writeStreamDo: [ :aStream | aStream nextPutAll: '0123456789abcdef0123456789abcdef01234567' ].
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isDone description: [ anOperation summary ].
	aRecordStep := anOperation steps
			detect: [ :each | each label = 'Record version' ].
	self
		assert: (aRecordStep message includesSubstring: 'gtoolkit 0123456789ab')
		description: [ aRecordStep message ].
	self
		assert: aWorkSession installation commit
		equals: '0123456789abcdef0123456789abcdef01234567'.
	^ anOperation
]

{ #category : 'examples - guards' }
GtLWorkbenchRefreshExamples >> refreshOfAnImageHoldingTheAgentFolderFailsItsGuard [
	"An agent folder inside the work session's image folder would go with the old image."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-6 Refresh never deletes the agent folder of the work session'>
	| aWorkbench aRequest aWorkSession anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self copies memoryCopyRequestIn: aWorkbench.
	aRequest
		agentFolderPolicy: (GtLInsideWorkSessionAgentFolderPolicy new
				folderName: 'image/agent';
				yourself).
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: aWorkSession shutdown isDone.
	self
		assert: aWorkSession agentFolder directory parent
		equals: aWorkSession installation directory.
	anOperation := aWorkSession refreshImage.
	self
		assertTheGuardOf: anOperation
		failed: 'the agent folder is inside the image folder: refresh would delete it'
		keeping: aWorkSession.
	self assert: aWorkSession agentFolder directory exists.
	^ anOperation
]

{ #category : 'examples - guards' }
GtLWorkbenchRefreshExamples >> refreshOfAnImageOutsideItsSessionFolderFailsItsGuard [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-6 Refresh replaces only an image folder of the work session''s own folder'>
	| aWorkbench aWorkSession anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	aWorkSession installation
		directory: aWorkbench layout root / 'elsewhere' / 'image'.
	anOperation := aWorkSession refreshImage.
	^ self
		assertTheGuardOf: anOperation
		failed: 'not an image folder of this work session: '
		keeping: aWorkSession
]

{ #category : 'examples - guards' }
GtLWorkbenchRefreshExamples >> refreshOfAnInstallationNoLongerOwnedFailsItsGuard [
	"The plan was made, and the work session's state judged, while the work session owned its image; when its first step runs, the installation is one the session only uses: the guard asks the fact again and replaces nothing."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-6 Refresh replaces only an installation the work session owns, asked on fresh state in its first step'>
	| aWorkbench aWorkSession anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	anOperation := aWorkSession newOperation: #refreshImage with: nil.
	anOperation buildSteps.
	GtLWorkbenchBridgeExamples new
		submit: anOperation
		to: aWorkSession
		withExampleRule: [ aWorkSession installation owned: false.
			nil ].
	^ self
		assertTheGuardOf: anOperation
		failed: 'is not owned by this work session'
		keeping: aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> refreshRefusesUnsavedWorkInARepositoryItDoesNotKeep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-6 a repository that Refresh does not keep is read with git status --porcelain and git rev-list on fresh state; uncommitted or unpushed work refuses the refresh before anything is removed'>
	| aWorkbench aRequest aWorkSession aProcessService anOperation theMessages |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self copies memoryCopyRequestIn: aWorkbench.
	aRequest draftSpec imageSource plan
		keptOnRefresh: #('pharo-local/ombu-sessions').
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: aWorkSession shutdown isDone.
	aProcessService := aWorkbench system host processes.
	aProcessService
		answer: ' M src/Changed.class.st'
		toShortCommandsIncluding: 'feenkcom/gtoolkit status --porcelain'.
	theMessages := OrderedCollection new.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isFailed.
	theMessages add: anOperation reason.
	aProcessService
		answer: ''
		toShortCommandsIncluding: 'feenkcom/gtoolkit status --porcelain'.
	aProcessService
		answer: '2'
		toShortCommandsIncluding: 'feenkcom/gtoolkit rev-list'.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isFailed.
	theMessages add: anOperation reason.
	self
		assert: (theMessages collect: [ :each | each copyUpTo: $: ]) asArray
		equals: #('pharo-local/iceberg/feenkcom/gtoolkit has uncommitted changes and refresh does not keep it' 'pharo-local/iceberg/feenkcom/gtoolkit has 2 commits on no remote and refresh does not keep it').
	self
		assert: anOperation failedStep label
		equals: 'Check the image can be replaced'.
	self
		assert: aWorkSession installation directory
		equals: aWorkSession directory / 'image'.
	self assert: (aWorkSession directory / 'image.new') exists not.
	self assert: (aWorkSession installation isCompleteOn: GtLHost macOS).
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ theMessages
]

{ #category : 'examples - guards' }
GtLWorkbenchRefreshExamples >> refreshWhileAVmStartedByHandRunsTheImageFailsItsGuard [
	"The work session is stopped, yet a VM started by hand runs its image: the guard asks the operating system for the image's live claims, not only the work session's record."

	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-6 Refresh never replaces an image that a VM runs'>
	| aWorkbench aWorkSession aProcessService aByHand anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	aProcessService := aWorkbench system host processes.
	aByHand := GtLCommand
			executable: './GlamorousToolkit.app/Contents/MacOS/GlamorousToolkit-cli'
			arguments: #('GlamorousToolkit.image' '--interactive').
	aByHand workingDirectory: aWorkSession installation directory.
	aProcessService imageBehavior: #startupPending.
	aProcessService spawnDetached: aByHand.
	aProcessService imageBehavior: #ready.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	anOperation := aWorkSession refreshImage.
	^ self
		assertTheGuardOf: anOperation
		failed: ' is alive: stop the image first'
		keeping: aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> refreshWithAMissingSourceLeavesTheOldImageStopped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-6 the first step asks the image source on fresh state; a source that cannot provide a new image refuses the refresh and the old image stays Stopped'>
	| aWorkbench aWorkSession anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	(aWorkbench layout root fileSystem / 'installations' / 'gt-dev') deleteAll.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isFailed.
	self
		assert: anOperation failedStep label
		equals: 'Check the image can be replaced'.
	self
		assert: (anOperation reason
				includesSubstring: 'the image source cannot provide a new image: no .image file').
	self assert: (aWorkSession installation isCompleteOn: GtLHost macOS).
	self
		assert: (aWorkSession installation directory / 'GlamorousToolkit.changes') contents
		equals: 'changes of the source image and of the session'.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ anOperation
]

{ #category : 'fixtures' }
GtLWorkbenchRefreshExamples >> stoppedReleaseIn: aWorkbench [
	| aWorkSession |
	aWorkSession := (aWorkbench
			create: ((GtLWorkSessionRequest
					workbench: aWorkbench
					profile: GtLWorkbenchProfile releaseWithClaudeInTerminal)
					title: 'Release';
					yourself)) workSession.
	self assert: aWorkSession shutdown isDone.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> swapThatCannotMoveTheOldImageNamesBothFolders [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-14 a swap whose rename fails says which folder it could not move where, and why; the old image stays in place, unmarked'>
	| aWorkbench aWorkSession anImage aTrash anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	anImage := aWorkSession installation directory.
	aTrash := aWorkbench layout root / 'no-trash-here' / 'old-image'.
	anOperation := GtLExampleStepsPlanner
			operationOf: #refreshImage
			in: aWorkSession
			steps: [ :aPlanner | 
				aPlanner
					addStep: 'Begin provisioning image.new'
					do: [ :aStep | 
						(GtLImageRefresh workSession: aWorkSession step: aStep)
							beginProvisioningIn: aStep ].
				aWorkSession spec imageSource
					addProvisioningActionsTo: aPlanner plan
					from: aPlanner facts
					planner: GtLRefreshImagePlanner new.
				aPlanner
					addStep: 'Swap into a folder that is not there'
					do: [ :aStep | 
						(GtLImageRefresh workSession: aWorkSession step: aStep)
							moveOldImageAsideTo: aTrash
							image: anImage ] ].
	self assert: anOperation prepareToSubmit isNil.
	anOperation run.
	self assert: anOperation isFailed.
	self
		assert: (anOperation reason
				beginsWith: 'could not move ' , anImage fullName , ' to ' , aTrash fullName , ': ')
		description: [ anOperation reason ].
	self assert: (anImage / 'GlamorousToolkit.image') exists.
	self assert: (anImage / GtLTrashEntry markerName) exists not.
	^ anOperation
]
