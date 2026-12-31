"
I am the rule of a GT release that follows the workbench setting GT release of new agent images ({{gtMethod:GtLWorkbenchSettings>>#releaseOfNewImages}}): the built-in profiles name me, and a source that names no rule follows me ({{gtMethod:GtLReleaseImageSource>>#choice}}).
"
Class {
	#name : 'GtLSettingReleaseChoice',
	#superclass : 'GtLReleaseChoice',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'kinds' }
GtLSettingReleaseChoice class >> formLabel [
	^ 'Workbench setting'
]

{ #category : 'kinds' }
GtLSettingReleaseChoice class >> key [
	^ #setting
]

{ #category : 'resolving' }
GtLSettingReleaseChoice >> effectiveIn: aWorkbench [
	^ aWorkbench settings releaseOfNewImages
]

{ #category : 'testing' }
GtLSettingReleaseChoice >> followsTheSetting [
	^ true
]

{ #category : 'converting' }
GtLSettingReleaseChoice >> jsonValue [
	"Never stored: a setting that follows itself is the default (GtLReleaseChoiceSettingType>>#problemsOf:)."

	^ nil
]

{ #category : 'printing' }
GtLSettingReleaseChoice >> label [
	^ 'the workbench setting'
]

{ #category : 'resolving' }
GtLSettingReleaseChoice >> resolveIn: aWorkbench do: aBlock [
	"The setting's rule decides; a fixed tag it names is known from the setting."

	^ (self effectiveIn: aWorkbench)
		resolveIn: aWorkbench
		do: [ :aTag :anOrigin | 
			aBlock
				value: aTag
				value: (anOrigin = #named ifTrue: [ #setting ] ifFalse: [ anOrigin ]) ]
]
