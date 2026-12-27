"
I am the step that asks the image to save itself and quit.

The endpoint asks through the image's verified control channel and waits until the process ended ({{gtMethod:GtLImageEndpoint>>#saveAndQuit:}}). An endpoint never kills an image that saves: a save cut by a kill leaves a broken image file. When no image process is alive I am satisfied and nothing is saved, which my step says when it is skipped.
"
Class {
	#name : 'GtLImageSaveAndQuitAction',
	#superclass : 'GtLImageStopAction',
	#category : 'Gt4Llm-Operations-Images-Images',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Images'
}

{ #category : 'declaring' }
GtLImageSaveAndQuitAction class >> hostIntent [
	^ #stopImage
]

{ #category : 'declaring' }
GtLImageSaveAndQuitAction class >> jsonType [
	^ 'image.saveAndQuit'
]

{ #category : 'accessing' }
GtLImageSaveAndQuitAction >> goneText [
	^ 'no image process is alive: nothing to save'
]

{ #category : 'accessing' }
GtLImageSaveAndQuitAction >> label [
	^ 'Save and quit image'
]

{ #category : 'running' }
GtLImageSaveAndQuitAction >> performIn: aStep [
	^ (self endpointIn: aStep) saveAndQuit: aStep
]

{ #category : 'accessing' }
GtLImageSaveAndQuitAction >> skippedReasonFrom: aCheckReason [
	"Skipped as a commit point, I never saved: the image was not running."

	^ 'the image was not running, so nothing was saved'
]
