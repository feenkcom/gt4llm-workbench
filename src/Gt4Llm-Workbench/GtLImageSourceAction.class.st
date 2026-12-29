"
I am a typed action that is one step of an image source's plan fragment.

My parameters are my label and the record of the image source ({{gtClass:TGtLImageSourceStep}}); when my step runs I read the record back ({{gtMethod:TGtLImageSourceStep>>#imageSource}}) and perform through that image source, on the installation my step's operation provisions ({{gtMethod:GtLWorkSession>>#installationIn:}}: `image.new` in a Refresh image or Update image). So the plan shows which source it installs from, and the journal reads the step back without the source's class. Each subclass is one step and names the host intent it needs ({{gtMethod:GtLAction class>>#hostIntent}}).
"
Class {
	#name : 'GtLImageSourceAction',
	#superclass : 'GtLWorkSessionAction',
	#traits : 'TGtLImageSourceStep',
	#classTraits : 'TGtLImageSourceStep classTrait',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'testing' }
GtLImageSourceAction class >> isAbstract [
	^ self == GtLImageSourceAction
]
