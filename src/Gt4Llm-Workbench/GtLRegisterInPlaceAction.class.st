"
I am the step of an existing installation image source: I use the installation where it is and change nothing.

My step's message names the installation's path and that it is never deleted with the work session ({{gtClass:GtLExistingInstallationImageSource}}). My persisted type is session.registerInPlace.
"
Class {
	#name : 'GtLRegisterInPlaceAction',
	#superclass : 'GtLImageSourceAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLRegisterInPlaceAction class >> jsonType [
	^ 'session.registerInPlace'
]

{ #category : 'accessing' }
GtLRegisterInPlaceAction >> intent [
	^ 'uses the installation where it is; it is never deleted with the work session'
]

{ #category : 'running' }
GtLRegisterInPlaceAction >> performIn: aContext [
	^ aContext
		message: self imageSource path , ' (never deleted with the work session)'
]
