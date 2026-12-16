"
I am the step builder of Refresh image and Update image. Refresh replaces the image folder of a stopped work session that owns it and removes nothing before the new image exists: a guard on fresh state, the image source provisions image.new, then a swap by renames only that moves the kept parts (keptOnRefresh) into the new image; a refresh that fails before the swap leaves the old image as it was. Update is Refresh, then the code transfer's before-start steps, then a start of the image; when the code transfer replays nothing, Update says first that the image's own changes are not replayed.
"
Class {
	#name : 'GtLImageRefreshStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#instVars : [
		'oldInstallation',
		'newInstallation',
		'isSwapped'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> addRefreshStepsTo: anOperation [
	"Nothing is removed before the new image exists: the guards ask the image source on fresh state, the source provisions image.new, the code transfer carries the session's own work while the old image's Epicea stores still exist, and only then the folders are swapped by rename and the descriptor names the new image. A failed refresh leaves the old image as it was."

	(anOperation
		addStep: 'Check the image can be replaced'
		do: [ :aStep | self checkGuards: aStep ])
		beGuard: 'refuses unless the image is the session''s own and stopped, nothing links into it, its source can provide a new one and no repository with unsaved work would be lost; nothing is changed yet'.
	(anOperation
		addStep: 'Begin provisioning image.new'
		do: [ :aStep | self beginProvisioning: aStep ])
		intent: 'the new image is provisioned beside the old one, in image.new'.
	workSession spec imageSource
		addProvisioningStepsTo: anOperation
		for: workSession.
	workSession codeTransfer addStepsForUpdateTo: anOperation for: workSession.
	(anOperation
		addStep: 'Swap in the new image'
		do: [ :aStep | self swapIn: aStep ])
		beCommitPoint: 'renames image.new into place; the old image is gone after this step'.
	anOperation addEndAction: [ :anEndedOperation | self restoreUnlessSwapped ]
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> addUpdateStepsTo: anOperation [
	self addRefreshStepsTo: anOperation.
	workSession codeTransfer addStepsBeforeStartTo: anOperation for: workSession.
	(GtLImageStartStepBuilder workSession: workSession) addStartImageStepsTo: anOperation
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> beginProvisioning: aStep [
	| aDirectory |
	oldInstallation := workSession installation.
	aDirectory := workSession directory / 'image.new'.
	GtLSafeDeletion new deleteTree: aDirectory.
	newInstallation := (workSession spec imageSource installationFor: workSession)
			directory: aDirectory;
			replacing: oldInstallation;
			yourself.
	newInstallation beginProvisioning.
	workSession installation: newInstallation.
	aStep
		message: 'provisioning ' , aDirectory fullName , '; '
				, oldInstallation directory basename , ' stays until the swap'
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> checkGuards: aStep [
	"Fresh state before anything is removed: the installation is the session's own, no VM runs from it, no other work session links into it, the image source can provide a new one now, and no repository that Refresh does not keep has uncommitted or unpushed work."

	| anInstallation theClaims theProblems |
	anInstallation := workSession installation.
	anInstallation isOwnedByWorkSession
		ifFalse: [ self
				error: 'the image at ' , anInstallation directory fullName
						, ' is not owned by this work session: refresh never replaces an installation the session only uses' ].
	anInstallation directory parent = workSession directory
		ifFalse: [ self
				error: 'not an image folder of this work session: ' , anInstallation directory fullName ].
	theClaims := workSession imageController myLiveClaims
			, (anInstallation liveClaimsWith: self processRunner).
	theClaims
		ifNotEmpty: [ self
				error: 'the image process ' , theClaims first value pid printString
						, ' is alive: stop the image first' ].
	(workSession workSessionsLinkingInto: anInstallation directory)
		ifNotEmpty: [ :theOthers | 
			self
				error: theOthers first name , ' links into this image: refresh would break its links' ].
	(workSession agentFolder notNil
		and: [ workSession agentFolder directory = anInstallation directory
				or: [ anInstallation directory containsPath: workSession agentFolder directory path ] ])
		ifTrue: [ self
				error: 'the agent folder is inside the image folder: refresh would delete it' ].
	theProblems := workSession spec imageSource freshProblemsFor: workSession.
	theProblems
		ifNotEmpty: [ self
				error: 'the image source cannot provide a new image: ' , theProblems first ].
	self checkRepositoriesNotKeptIn: anInstallation directory.
	aStep
		message: 'stopped; ' , anInstallation directory fullName , ' will be replaced, keeping '
				, (', ' join: self keptPaths)
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> checkRepositoriesNotKeptIn: anImageDirectory [
	(self repositoriesNotKeptIn: anImageDirectory)
		do: [ :aRepository | 
			(self workInRepository: aRepository)
				ifNotNil: [ :aProblem | 
					self
						error: (aRepository relativeTo: anImageDirectory) pathString , ' ' , aProblem
								, ' and refresh does not keep it: commit and push it, or keep it in the copy plan' ] ]
]

{ #category : 'private - swap' }
GtLImageRefreshStepBuilder >> commitSwapInto: anImage [
	newInstallation swapInto: anImage at: workSession now.
	isSwapped := true.
	workSession writeDescriptor
]

{ #category : 'private - swap' }
GtLImageRefreshStepBuilder >> deleteOldImageIn: aTrash keeping: theMoved step: aStep [
	| anEntry aDeletion |
	anEntry := GtLTrashEntry on: aTrash.
	anEntry markCommitted.
	aDeletion := GtLSafeDeletion new.
	[ aDeletion deleteTree: aTrash ]
		on: Error
		do: [ :anError | 
			anEntry markInterrupted.
			^ aStep
				message: 'kept ' , (', ' join: theMoved)
						, '; the old image stays in trash for the sweep: '
						, anError messageText asString ].
	aStep message: (self swapMessageKeeping: theMoved deletion: aDeletion)
]

{ #category : 'private' }
GtLImageRefreshStepBuilder >> dropKeptPartsOfTheNewImage [
	"The new image's own copy of a kept part is replaced by the session's: it is deleted inside image.new before anything of the old image moves."

	self keptPaths
		do: [ :each | 
			| anOld |
			anOld := oldInstallation directory resolveString: each.
			(anOld exists or: [ anOld isSymlink ])
				ifTrue: [ GtLSafeDeletion new
						deleteTree: (newInstallation directory resolveString: each) ] ]
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> keep: aRelativePath from: anOldImage into: aNewImage [
	"The new image's own copy was dropped before the swap began (dropKeptPartsOfTheNewImage): this is a rename only."

	| anOld aNew |
	anOld := anOldImage resolveString: aRelativePath.
	(anOld exists or: [ anOld isSymlink ]) ifFalse: [ ^ false ].
	aNew := aNewImage resolveString: aRelativePath.
	aNew parent ensureCreateDirectory.
	self move: anOld to: aNew.
	^ true
]

{ #category : 'accessing' }
GtLImageRefreshStepBuilder >> keptPaths [
	^ workSession spec imageSource keptOnRefresh
]

{ #category : 'accessing' }
GtLImageRefreshStepBuilder >> label [
	^ 'Image refresh'
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> move: aReference to: aTarget [
	aReference fileSystem rename: aReference to: aTarget
]

{ #category : 'private - swap' }
GtLImageRefreshStepBuilder >> moveOldImageAsideTo: aTrash image: anImage [
	"Answers the kept parts that moved into the new image. A failed rename puts everything back."

	| theMoved |
	theMoved := OrderedCollection new.
	[ self moveOldImageTo: aTrash.
	self keptPaths
		do: [ :each | 
			(self
				keep: each
				from: aTrash
				into: newInstallation directory) ifTrue: [ theMoved add: each ] ].
	self move: newInstallation directory to: anImage ]
		on: Error
		do: [ :anError | 
			self
				putBack: theMoved
				from: newInstallation directory
				into: aTrash
				image: anImage.
			(GtLTrashEntry on: anImage) unmark.
			anError pass ].
	^ theMoved
]

{ #category : 'private' }
GtLImageRefreshStepBuilder >> moveOldImageTo: aTrash [
	(GtLTrashEntry on: oldInstallation directory)
		markRefreshFor: workSession workbench
		sessionDirectory: workSession directory
		kept: self keptPaths.
	self move: oldInstallation directory to: aTrash
]

{ #category : 'accessing' }
GtLImageRefreshStepBuilder >> processRunner [
	^ workSession environment processRunner
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> putBack: theKeptPaths from: aNewImage into: anOldImage image: anImage [
	theKeptPaths
		do: [ :each | self move: (aNewImage resolveString: each) to: (anOldImage resolveString: each) ].
	(anOldImage exists and: [ anImage exists not ])
		ifTrue: [ self move: anOldImage to: anImage ]
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> repositoriesNotKeptIn: anImageDirectory [
	"The git repositories of the image that no kept path contains."

	| theKept |
	theKept := self keptPaths
			collect: [ :each | anImageDirectory resolveString: each ].
	^ (self repositoryWork repositoriesIn: anImageDirectory)
		reject: [ :each | theKept anySatisfy: [ :aKept | aKept = each or: [ aKept contains: each ] ] ]
]

{ #category : 'private' }
GtLImageRefreshStepBuilder >> repositoryWork [
	^ GtLRepositoryWork runner: self processRunner
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> restoreUnlessSwapped [
	"The end action of Refresh and Update: unless the new image was swapped in, the session keeps its old installation and image.new is removed."

	(isSwapped = true or: [ oldInstallation isNil ]) ifTrue: [ ^ self ].
	workSession installation: oldInstallation.
	GtLSafeDeletion new deleteTree: newInstallation directory
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> swapIn: aStep [
	"Renames only. The new image's own copies of the kept parts go first, inside image.new, while the old image is still in place. Then the old image goes to trash with a marker that records the phase, the kept parts move from it into the new image, and the new image takes the old name. The descriptor write that names the new image is the commit point: before it the sweep rolls back, after it the sweep rolls forward."

	| anImage aTrash theMoved |
	anImage := oldInstallation directory.
	self dropKeptPartsOfTheNewImage.
	aTrash := self trashEntry.
	theMoved := self moveOldImageAsideTo: aTrash image: anImage.
	self commitSwapInto: anImage.
	self
		deleteOldImageIn: aTrash
		keeping: theMoved
		step: aStep
]

{ #category : 'private - swap' }
GtLImageRefreshStepBuilder >> swapMessageKeeping: theMoved deletion: aDeletion [
	^ (newInstallation version ifNil: [ 'an unknown version' ]) asString
		, ' installed, kept '
		, (theMoved ifEmpty: [ 'nothing' ] ifNotEmpty: [ ', ' join: theMoved ])
		, '; the old image went to trash and was deleted ('
		, aDeletion count printString , ' entries, ' , aDeletion links printString
		, ' links not followed)'
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> trashEntry [
	^ workSession workbench layout trashDirectory ensureCreateDirectory
		/ (workSession directory basename , '-image-' , UUID new asString36)
]

{ #category : 'steps' }
GtLImageRefreshStepBuilder >> workInRepository: aRepository [
	^ self repositoryWork workIn: aRepository
]
