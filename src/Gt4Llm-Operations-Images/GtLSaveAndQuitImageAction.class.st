"
I am the step that asks the image to save itself and quit.

The image controller asks through the image's verified control channel and waits until the process ended ({{gtMethod:GtLImageController>>#saveAndQuit:}}). An image controller never kills an image that saves: a save cut by a kill leaves a broken image file. When no image process is alive I am satisfied and nothing is saved, which my step says when it is skipped.
"
Class {
	#name : 'GtLSaveAndQuitImageAction',
	#superclass : 'GtLImageStopAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLSaveAndQuitImageAction class >> hostIntent [
	^ #stopImage
]

{ #category : 'declaring' }
GtLSaveAndQuitImageAction class >> jsonType [
	^ 'image.saveAndQuit'
]

{ #category : 'accessing' }
GtLSaveAndQuitImageAction >> goneText [
	^ 'no image process is alive: nothing to save'
]

{ #category : 'accessing' }
GtLSaveAndQuitImageAction >> label [
	^ 'Save and quit image'
]

{ #category : 'running' }
GtLSaveAndQuitImageAction >> performIn: aContext [
	^ (self controllerIn: aContext) saveAndQuit: aContext
]

{ #category : 'accessing' }
GtLSaveAndQuitImageAction >> skippedReasonFrom: aCheckReason [
	"Skipped as a commit point, I never saved: the image was not running."

	^ 'the image was not running, so nothing was saved'
]
