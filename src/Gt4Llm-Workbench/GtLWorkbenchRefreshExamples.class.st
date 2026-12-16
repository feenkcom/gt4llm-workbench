"
I am the examples of Refresh and Update, which never lose the work of a work session and never leave it without an image: the kept parts move into the new image, a repository that is not kept is checked with git on fresh state, a source that cannot provide a new image or a failed provisioning leaves the old image Stopped, and provisioning is a fact the core writes.
"
Class {
	#name : 'GtLWorkbenchRefreshExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'fixtures' }
GtLWorkbenchRefreshExamples >> copies [
	^ GtLWorkbenchImageSourceExamples new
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
		writeStreamDo: [ :aStream | aStream nextPutAll: 'the saved session image' ].
	aWorkbench environment processRunner longBehavior: #fails.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isFailed.
	self assert: anOperation failedStep label equals: 'Unpack release'.
	self assert: (aWorkSession directory / 'image.new') exists not.
	self assert: anImage contents equals: 'the saved session image'.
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
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/request-1.10 real git in a temp folder; a commit on a detached HEAD, a repository without upstream, a stash and a failed git call are work (refuse), a clean pushed clone is not'>
	| aRoot aRunner aWorkbench aRefresh git anOrigin aClone theAnswers |
	aRoot := (FileLocator temp / ('gtl-git-' , UUID new asString36))
			asFileReference ensureCreateDirectory.
	aRunner := GtLProcessRunner new.
	git := [ :aFolder :theArguments | 
		| aResult |
		aResult := aRunner
				runShort: (GtLCommand
						executable: '/usr/bin/git'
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
	aWorkbench environment processRunner: aRunner.
	aRefresh := GtLImageRefreshStepBuilder
			workSession: (aWorkbench create: (self copies memoryCopyRequestIn: aWorkbench)) workSession.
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
	aWorkbench environment processRunner longBehavior: #fails.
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
	self assert: aWorkSession installation vmExecutable exists.
	self assert: aWorkSession installation isComplete not.
	self assert: aWorkSession status state equals: GtLWorkSessionState incomplete.
	aDescriptor := GtLWorkSessionDescriptor
			readFromDirectory: aWorkSession directory.
	self assert: (aDescriptor installation at: 'provisioning') equals: 'started'.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchRefreshExamples >> refreshInterruptedAfterTheOldImageWentToTrashKeepsTheKeptParts [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-14 a refresh has a commit point (the descriptor write that names the new image); a manager that dies after the old image went to trash and before the commit leaves an entry the next activation rolls back: the old image with its kept parts is back, image.new is dropped'>
	| aWorkbench aWorkSession aRepository aRefresh anOperation aTrash aNext aRow |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench lease acquire.
	aWorkSession := self copies stoppedCopyIn: aWorkbench.
	aRepository := aWorkSession installation directory / 'pharo-local' / 'iceberg'
			/ 'feenkcom' / 'gtoolkit'.
	aRepository / 'Uncommitted.st'
		writeStreamDo: [ :aStream | aStream nextPutAll: 'work of the session' ].
	aRefresh := GtLImageRefreshStepBuilder workSession: aWorkSession.
	aTrash := aWorkbench layout trashDirectory ensureCreateDirectory
			/ 'dying-image'.
	anOperation := GtLWorkSessionOperation
			kindKey: #refreshImage
			workSession: aWorkSession
			builder: [ :anOperationToBuild | 
				anOperationToBuild
					addStep: 'Begin provisioning image.new'
					do: [ :aStep | aRefresh beginProvisioning: aStep ].
				aWorkSession spec imageSource
					addProvisioningStepsTo: anOperationToBuild
					for: aWorkSession.
				anOperationToBuild
					addStep: 'Swap until the manager dies'
					do: [ :aStep | 
						aRefresh dropKeptPartsOfTheNewImage.
						aRefresh moveOldImageTo: aTrash ] ].
	anOperation run.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (aTrash / 'pharo-local' / 'iceberg' / 'feenkcom' / 'gtoolkit' / 'Uncommitted.st')
				exists.
	self assert: (aWorkSession directory / 'image') exists not.
	aWorkbench monitor stop.
	aWorkbench lease release.
	aNext := GtLWorkbench
			root: aWorkbench layout root
			environment: aWorkbench environment.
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
	self assert: aRow installation isComplete.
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
GtLWorkbenchRefreshExamples >> refreshRefusesUnsavedWorkInARepositoryItDoesNotKeep [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-3.9 agent-workbench/rule-6 a repository that Refresh does not keep is read with git status --porcelain and git rev-list on fresh state; uncommitted or unpushed work refuses the refresh before anything is removed'>
	| aWorkbench aRequest aWorkSession aRunner anOperation theMessages |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self copies memoryCopyRequestIn: aWorkbench.
	aRequest draftSpec imageSource plan
		keptOnRefresh: #('pharo-local/ombu-sessions').
	aWorkSession := (aWorkbench create: aRequest) workSession.
	self assert: aWorkSession shutdown isDone.
	aRunner := aWorkbench environment processRunner.
	aRunner
		answer: ' M src/Changed.class.st'
		toShortCommandsIncluding: 'feenkcom/gtoolkit status --porcelain'.
	theMessages := OrderedCollection new.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isFailed.
	theMessages add: anOperation failure messageText.
	aRunner
		answer: ''
		toShortCommandsIncluding: 'feenkcom/gtoolkit status --porcelain'.
	aRunner answer: '2' toShortCommandsIncluding: 'feenkcom/gtoolkit rev-list'.
	anOperation := aWorkSession refreshImage.
	self assert: anOperation isFailed.
	theMessages add: anOperation failure messageText.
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
	self assert: aWorkSession installation isComplete.
	self assert: aWorkSession status state equals: GtLWorkSessionState stopped.
	^ theMessages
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
		assert: (anOperation failure messageText
				includesSubstring: 'the image source cannot provide a new image: no .image file').
	self assert: aWorkSession installation isComplete.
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
