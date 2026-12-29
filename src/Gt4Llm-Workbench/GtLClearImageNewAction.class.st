"
I am the step of Refresh image and Update image that begins the provisioning of the new image in the session's `image.new` folder, which I clear first.

The new image is made beside the old one: the descriptor and the work session's installation still name the old image, and only the steps of this operation see the new one until the swap ({{gtMethod:GtLImageRefresh>>#beginProvisioningIn:}}). Unless the new image is swapped in, `image.new` is removed when the operation ends ({{gtMethod:GtLImageRefresh>>#discardUnlessSwapped}}). My undo ({{gtClass:GtLRemoveImageNewAction}}) removes it too, which matters for an operation cut before its swap and undone after a restart, where no end action ran. {{gtClass:GtLRefreshImagePlanner}} adds me after its guard.
"
Class {
	#name : 'GtLClearImageNewAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLClearImageNewAction class >> hostIntent [
	^ #refreshImage
]

{ #category : 'declaring' }
GtLClearImageNewAction class >> jsonType [
	^ 'session.clearImageNew'
]

{ #category : 'accessing' }
GtLClearImageNewAction >> intent [
	^ 'the new image is provisioned beside the old one, in image.new'
]

{ #category : 'accessing' }
GtLClearImageNewAction >> label [
	^ 'Begin provisioning image.new'
]

{ #category : 'running' }
GtLClearImageNewAction >> performIn: aContext [
	(GtLImageRefresh workSession: (self workSessionIn: aContext) step: aContext)
		beginProvisioningIn: aContext
]

{ #category : 'running' }
GtLClearImageNewAction >> undoActionIn: aContext [
	"image.new is the work session's by its place and only this operation uses it: its undo removes it (GtLRemoveImageNewAction), also after a restart, where no end action ran."

	^ GtLRemoveImageNewAction new
]
