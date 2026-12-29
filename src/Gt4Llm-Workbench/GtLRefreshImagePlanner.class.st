"
I plan Refresh image: a stopped work session that owns its image folder gets a new image from its image source, keeping its own work.

My kind is {{gtMethod:GtLOperationKind class>>#refreshImage}}, shown with its plan first; it replaces the image, so an Undo of it is refused once a later Refresh or Update swapped in a newer one. Nothing is removed before the new image exists ({{gtClass:GtLImageRefresh}}):
- a guard on fresh state (read when the step runs, not the monitor's latest probe; see {{gtClass:GtLWorkSession}}, {{gtClass:GtLCheckRefreshableAction}}), then `image.new` is cleared for the new image ({{gtClass:GtLClearImageNewAction}})
- the image source's plan fragment provisions `image.new` ({{gtMethod:GtLImageSource>>#addProvisioningActionsTo:from:planner:}}); the image source is read as a fact
- the session's own work is carried into a file named by this operation, while the old image's Epicea stores still exist ({{gtClass:GtLCarryOwnWorkAction}})
- the swap of the folders by rename, the commit point ({{gtClass:GtLSwapInNewImageAction}})

{{gtClass:GtLUpdateImagePlanner}} adds a start after the swap.
"
Class {
	#name : 'GtLRefreshImagePlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLRefreshImagePlanner >> addRefreshStepsTo: aPlan from: aFacts [
	"Nothing is removed before the new image exists: the guard asks on fresh state, the source provisions image.new, the session's own work is carried while the old image's Epicea stores still exist, into a file named by this operation, and only then the folders are swapped by rename and the descriptor names the new image."

	| aWorkSession aCarry |
	aWorkSession := aFacts target workSession.
	aFacts at: 'imageSource'.
	(self
		add: GtLCheckRefreshableAction new
		to: aPlan
		from: aFacts) role: #guard.
	self
		add: GtLClearImageNewAction new
		to: aPlan
		from: aFacts.
	aWorkSession spec imageSource
		addProvisioningActionsTo: aPlan
		from: aFacts
		planner: self.
	aCarry := GtLCarriedWork workSession: aWorkSession operation: aPlan id.
	(self
		add: (GtLCarryOwnWorkAction file: aCarry file file basename)
		to: aPlan
		from: aFacts) intent: aCarry carryIntent.
	(self
		add: GtLSwapInNewImageAction new
		to: aPlan
		from: aFacts) beCommitPoint.
	^ aPlan
]

{ #category : 'planning' }
GtLRefreshImagePlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	^ self addRefreshStepsTo: aPlan from: aFacts
]

{ #category : 'accessing' }
GtLRefreshImagePlanner >> kindKey [
	^ #refreshImage
]
