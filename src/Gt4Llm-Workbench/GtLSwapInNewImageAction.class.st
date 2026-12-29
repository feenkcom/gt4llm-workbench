"
I am the commit point of Refresh image and Update image: the step that swaps the new image into the place of the old one.

The swap is renames only ({{gtMethod:GtLImageRefresh>>#swapIn:}}): the new image's own copies of the kept parts are dropped, the old image goes to the trash with a marker that names the phase, the parts the image source keeps from it ({{gtMethod:GtLImageSource>>#keptOnRefresh}}, such as the git repositories and Epicea sessions of a plain GT image) move into the new image, the descriptor that names the new image is written, and the old image is deleted from the trash. After me the old image is gone. My host intent is #refreshImage. {{gtClass:GtLRefreshImagePlanner}} adds me last.
"
Class {
	#name : 'GtLSwapInNewImageAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLSwapInNewImageAction class >> hostIntent [
	^ #refreshImage
]

{ #category : 'declaring' }
GtLSwapInNewImageAction class >> jsonType [
	^ 'session.swapInNewImage'
]

{ #category : 'accessing' }
GtLSwapInNewImageAction >> intent [
	^ 'renames image.new into place; the old image is gone after this step'
]

{ #category : 'accessing' }
GtLSwapInNewImageAction >> label [
	^ 'Swap in the new image'
]

{ #category : 'running' }
GtLSwapInNewImageAction >> performIn: aContext [
	(GtLImageRefresh workSession: (self workSessionIn: aContext) step: aContext)
		swapIn: aContext
]
