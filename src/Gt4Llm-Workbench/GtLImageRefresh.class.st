"
I am what the steps of Refresh image and Update image do to the image folder of a stopped work session: I replace it by a new installation without removing anything before the new one exists.

Each step makes me for its work session and step ({{gtMethod:GtLImageRefresh class>>#workSession:step:}}):
- {{gtMethod:GtLImageRefresh>>#checkGuardsIn:}}, the guard on fresh state (read when the step runs, not the monitor's latest probe; see {{gtClass:GtLWorkSession}}): the installation is the session's own, no image runs from it, no other work session links into it, the agent folder is not inside it, the image source can provide a new one, and no git repository that is not kept has work that exists nowhere else;
- {{gtMethod:GtLImageRefresh>>#beginProvisioningIn:}} clears `image.new`, where the image source's plan fragment then provisions the new installation;
- {{gtMethod:GtLImageRefresh>>#swapIn:}}, the commit point, swaps by renames only: the old image goes to the trash, the kept parts ({{gtMethod:GtLImageSource>>#keptOnRefresh}}, the git repositories and Epicea sessions by default) move into the new image, which takes the old name.

Only the steps of the operation see the new installation ({{gtMethod:GtLWorkSession>>#installationIn:}}); the work session's installation changes when the swap commits. Unless the swap ran, the operation's end removes `image.new` and the session stays on its old image ({{gtMethod:GtLImageRefresh>>#discardUnlessSwapped}}); after a restart an interrupted operation runs no end action, and the next Refresh or the undo of the provisioning removes `image.new`.
"
Class {
	#name : 'GtLImageRefresh',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'oldInstallation',
		'newInstallation',
		'step'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLImageRefresh class >> workSession: aWorkSession [
	^ self workSession: aWorkSession step: nil
]

{ #category : 'instance creation' }
GtLImageRefresh class >> workSession: aWorkSession step: aContext [
	^ self new setWorkSession: aWorkSession step: aContext
]

{ #category : 'steps' }
GtLImageRefresh >> beginProvisioningIn: aContext [
	"image.new is cleared and the new installation is provisioned there for the steps of this operation only; the work session and the descriptor still name the old one until the swap. However the operation ends, unless the new image was swapped in, image.new is removed (discardUnlessSwapped)."

	| aDirectory |
	aDirectory := workSession directory / 'image.new'.
	aContext host deleteTree: aDirectory.
	newInstallation := (workSession spec imageSource installationFor: workSession)
			directory: aDirectory;
			yourself.
	newInstallation beginProvisioning.
	workSession beginReplacingInstallationBy: newInstallation in: aContext.
	aContext addEndAction: [ :anEndedOperation | self discardUnlessSwapped ].
	aContext
		message: 'provisioning ' , aDirectory fullName , '; '
				, oldInstallation directory basename , ' stays until the swap'
]

{ #category : 'steps' }
GtLImageRefresh >> checkGuardsIn: aContext [
	"Fresh state before anything is removed: the installation is the session's own, no VM runs from it, no other work session links into it, the image source can provide a new one now, and no repository that Refresh does not keep has uncommitted or unpushed work."

	| anInstallation theClaims theProblems |
	anInstallation := oldInstallation.
	anInstallation isOwnedByWorkSession
		ifFalse: [ self
				error: 'the image at ' , anInstallation directory fullName
						, ' is not owned by this work session: refresh never replaces an installation the session only uses' ].
	anInstallation directory parent = workSession directory
		ifFalse: [ self
				error: 'not an image folder of this work session: ' , anInstallation directory fullName ].
	theClaims := workSession imageController myLiveClaims
			, (anInstallation liveClaimsWith: self processes).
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
	aContext
		message: 'stopped; ' , anInstallation directory fullName , ' will be replaced, keeping '
				, (', ' join: self keptPaths)
]

{ #category : 'steps' }
GtLImageRefresh >> checkRepositoriesNotKeptIn: anImageDirectory [
	(self repositoriesNotKeptIn: anImageDirectory)
		do: [ :aRepository | 
			(self workInRepository: aRepository)
				ifNotNil: [ :aProblem | 
					self
						error: (aRepository relativeTo: anImageDirectory) pathString , ' ' , aProblem
								, ' and refresh does not keep it: commit and push it, or keep it in the copy plan' ] ]
]

{ #category : 'private - swap' }
GtLImageRefresh >> commitSwapInto: anImage [
	newInstallation swapInto: anImage at: workSession now.
	workSession commitReplacementBy: step operation.
	workSession writeDescriptor
]

{ #category : 'private - swap' }
GtLImageRefresh >> deleteOldImageIn: aTrash keeping: theMoved step: aContext [
	| anEntry aDeletion |
	anEntry := GtLTrashEntry on: aTrash host: aContext host.
	anEntry markCommitted.
	aDeletion := [ aContext host deleteTree: aTrash ]
			on: Error
			do: [ :anError | 
				anEntry markInterrupted.
				^ aContext
					message: 'kept ' , (', ' join: theMoved)
							, '; the old image stays in trash for the sweep: '
							, anError messageText asString ].
	aContext message: (self swapMessageKeeping: theMoved deletion: aDeletion)
]

{ #category : 'steps' }
GtLImageRefresh >> discardUnlessSwapped [
	"The end action of Refresh and Update in the image that ran them: unless the new image was swapped in, the work session never took it, and image.new is removed. After a restart an operation is inert and runs no end action: the work session still names its old image, and the next Refresh clears image.new."

	self isSwapped ifTrue: [ ^ self ].
	workSession forgetReplacementBy: step operation.
	self host deleteTree: newInstallation directory
]

{ #category : 'private' }
GtLImageRefresh >> dropKeptPartsOfTheNewImage [
	"The new image's own copy of a kept part is replaced by the session's: it is deleted inside image.new before anything of the old image moves. An unpacked release and a local build hold one; a copy leaves the kept parts out (GtLImageSource>>#pathsKeptFromTheImageReplacedBy:of:)."

	self keptPaths
		do: [ :each | 
			| anOld |
			anOld := oldInstallation directory resolveString: each.
			(anOld exists or: [ anOld isSymlink ])
				ifTrue: [ self host deleteTree: (newInstallation directory resolveString: each) ] ]
]

{ #category : 'private' }
GtLImageRefresh >> host [
	"The workbench's host, which makes every file change of the refresh (GtLHost)."

	^ workSession system host
]

{ #category : 'testing' }
GtLImageRefresh >> isSwapped [
	"Whether the new image took the old one's place: the work session holds it."

	^ workSession installation == newInstallation
]

{ #category : 'steps' }
GtLImageRefresh >> keep: aRelativePath from: anOldImage into: aNewImage [
	"The new image's own copy was dropped before the swap began (dropKeptPartsOfTheNewImage): this is a rename only."

	| anOld aNew |
	anOld := anOldImage resolveString: aRelativePath.
	(anOld exists or: [ anOld isSymlink ]) ifFalse: [ ^ false ].
	aNew := aNewImage resolveString: aRelativePath.
	self host ensureFolder: aNew parent.
	self move: anOld to: aNew.
	^ true
]

{ #category : 'accessing' }
GtLImageRefresh >> keptPaths [
	^ workSession spec imageSource keptOnRefresh
]

{ #category : 'steps' }
GtLImageRefresh >> move: aReference to: aTarget [
	[ self host rename: aReference to: aTarget ]
		on: Error
		do: [ :anError | 
			self
				error: 'could not move ' , aReference fullName , ' to ' , aTarget fullName , ': '
						, anError messageText asString ]
]

{ #category : 'private - swap' }
GtLImageRefresh >> moveOldImageAsideTo: aTrash image: anImage [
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
			(GtLTrashEntry on: anImage host: self host) unmark.
			anError pass ].
	^ theMoved
]

{ #category : 'private' }
GtLImageRefresh >> moveOldImageTo: aTrash [
	(GtLTrashEntry on: oldInstallation directory host: self host)
		markRefreshFor: workSession workbench
		sessionDirectory: workSession directory
		kept: self keptPaths.
	self move: oldInstallation directory to: aTrash
]

{ #category : 'accessing' }
GtLImageRefresh >> processes [
	"The processes service of the host (GtLProcessService)."

	^ workSession system host processes
]

{ #category : 'steps' }
GtLImageRefresh >> putBack: theKeptPaths from: aNewImage into: anOldImage image: anImage [
	theKeptPaths
		do: [ :each | self move: (aNewImage resolveString: each) to: (anOldImage resolveString: each) ].
	(anOldImage exists and: [ anImage exists not ])
		ifTrue: [ self move: anOldImage to: anImage ]
]

{ #category : 'steps' }
GtLImageRefresh >> repositoriesNotKeptIn: anImageDirectory [
	"The git repositories of the image that no kept path contains."

	| theKept |
	theKept := self keptPaths
			collect: [ :each | anImageDirectory resolveString: each ].
	^ (self repositoryWork repositoriesIn: anImageDirectory)
		reject: [ :each | theKept anySatisfy: [ :aKept | aKept = each or: [ aKept contains: each ] ] ]
]

{ #category : 'private' }
GtLImageRefresh >> repositoryWork [
	^ GtLRepositoryWork processes: self processes
]

{ #category : 'initialization' }
GtLImageRefresh >> setWorkSession: aWorkSession step: aContext [
	"The installation the work session holds, and the new one the operation of aContext provisions in image.new (GtLWorkSession>>#installationIn:): the same before the provisioning began."

	workSession := aWorkSession.
	step := aContext.
	oldInstallation := aWorkSession installation.
	newInstallation := aWorkSession installationIn: aContext
]

{ #category : 'steps' }
GtLImageRefresh >> swapIn: aContext [
	"Renames only. The new image's own copies of the kept parts go first, inside image.new, while the old image is still in place. Then the old image goes to trash with a marker that records the phase, the kept parts move from it into the new image, and the new image takes the old name. The descriptor write that names the new image is the commit point: before it the sweep rolls back, after it the sweep rolls forward."

	| anImage aTrash theMoved |
	oldInstallation == newInstallation
		ifTrue: [ self error: 'no new image is provisioned in image.new' ].
	anImage := oldInstallation directory.
	self dropKeptPartsOfTheNewImage.
	aTrash := self trashEntry.
	theMoved := self moveOldImageAsideTo: aTrash image: anImage.
	self commitSwapInto: anImage.
	self
		deleteOldImageIn: aTrash
		keeping: theMoved
		step: aContext
]

{ #category : 'private - swap' }
GtLImageRefresh >> swapMessageKeeping: theMoved deletion: aDeletion [
	^ (newInstallation version ifNil: [ 'an unknown version' ]) asString
		, ' installed, kept '
		, (theMoved ifEmpty: [ 'nothing' ] ifNotEmpty: [ ', ' join: theMoved ])
		, '; the old image went to trash and was deleted ('
		, aDeletion count printString , ' entries, ' , aDeletion links printString
		, ' links not followed)'
]

{ #category : 'steps' }
GtLImageRefresh >> trashEntry [
	^ (self host ensureFolder: workSession workbench layout trashDirectory)
		/ (workSession directory basename , '-image-' , UUID new asString36)
]

{ #category : 'steps' }
GtLImageRefresh >> workInRepository: aRepository [
	^ self repositoryWork workIn: aRepository
]

{ #category : 'accessing' }
GtLImageRefresh >> workSession [
	^ workSession
]
