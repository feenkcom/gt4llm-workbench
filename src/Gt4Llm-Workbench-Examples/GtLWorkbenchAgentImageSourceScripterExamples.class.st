"
I test, with Scripter, the image choices of the New session form and the lifecycle menu of a stopped copy.

The form is hosted as GT hosts it, in an inspector on a new request of a memory workbench with fakes ({{gtClass:GtLWorkbenchScripterExamples}} gives the helpers). The examples cover:
- the form offers the local build ({{gtClass:GtLLocalBuildImageSource}}) with its version field, and the copy of an installation ({{gtClass:GtLCopyInstallationImageSource}})
- choosing the copy asks for the installation, and Create makes the work session ({{gtMethod:GtLWorkbenchAgentImageSourceScripterExamples>>#formOffersLocalBuildAndCopyOfAnInstallation}})
- a stopped copy offers Refresh image and Update image in its Lifecycle menu, and Update copies the installation again and starts it ({{gtMethod:GtLWorkbenchAgentImageSourceScripterExamples>>#toolbarUpdatesAStoppedCopy}})

The form example, with its preview collapsed:

{{gtExample:GtLWorkbenchAgentImageSourceScripterExamples>>#formOffersLocalBuildAndCopyOfAnInstallation|codeExpanded=false|previewExpanded=false}}
"
Class {
	#name : 'GtLWorkbenchAgentImageSourceScripterExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples' }
GtLWorkbenchAgentImageSourceScripterExamples >> formOffersLocalBuildAndCopyOfAnInstallation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-12.4 agent-workbench/request-1.11 the form offers the local build (the profile''s version field) and the copy of an installation (its folder field); the copy is typed into, validated and created'>
	| aWorkbench aScripter aForm aLocalBuildId aCopyId |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	GtLWorkbenchAgentImageSourceExamples new
		sourceInstallationAt: (aWorkbench layout root fileSystem / 'installations' / 'gt-dev')
				ensureCreateDirectory.
	aLocalBuildId := self scripterExamples
			idOfProfileNamed: 'GT local build + Claude in Terminal'
			in: aWorkbench.
	aCopyId := self scripterExamples
			idOfProfileNamed: 'Copy of an installation + Claude in Terminal'
			in: aWorkbench.
	aScripter := self scripterExamples
			scripterOn: (GtInspectorTool forObject: aWorkbench newRequest)
			model: aWorkbench.
	aForm := self scripterExamples formIn: aScripter.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Choose the local build profile';
				id: aLocalBuildId ].
	self assert: aForm imageField imageChoice equals: #localBuild.
	self assert: aForm imageField imageText equals: 'bleeding-edge'.
	self assert: aForm imageField isImageFieldVisible.
	self
		assert: (aForm imageField imageCaptionText
				beginsWith: 'Local build: Version to build: bleeding-edge, latest-release or vX.Y.Z').
	self
		assert: ((self scripterExamples previewTextsOf: aForm)
				includes: 'Build image (gt-installer local-build bleeding-edge)').
	self assert: aForm problemTexts isEmpty.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Copy an installation instead';
				id: #copyOfInstallation ].
	self assert: aForm imageField imageChoice equals: #copyOfInstallation.
	self assert: aForm imageField imageText equals: ''.
	self
		assert: (aForm imageField imageCaptionText
				beginsWith: 'Copy of an installation: Installation to copy').
	self
		assert: (aForm problemTexts
				anySatisfy: [ :each | each includesSubstring: 'choose the installation to copy' ]).
	self assert: aForm isCreateEnabled not.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Focus the installation folder';
				id: #imageValue ].
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type the installation to copy';
				text: '/installations/gt-dev' ].
	aScripter pulseUntilReady.
	self
		assert: aForm request spec imageSource label
		equals: 'copy of /installations/gt-dev'.
	self assert: aForm problemTexts isEmpty.
	self
		assert: ((self scripterExamples previewTextsOf: aForm)
				includes: 'Copy files (APFS clone where possible)').
	self assert: aForm isCreateEnabled.
	aScripter
		clickStep: [ :s | 
			s
				label: 'Create';
				id: #create ].
	aScripter pulseUntilReady.
	self assert: aWorkbench workSessions size equals: 1.
	self
		assert: aWorkbench workSessions first installation buildKind
		equals: 'copy'.
	self assert: aScripter element pages size equals: 2.
	self scripterExamples assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'accessing' }
GtLWorkbenchAgentImageSourceScripterExamples >> scripterExamples [
	^ GtLWorkbenchScripterExamples new
]

{ #category : 'examples' }
GtLWorkbenchAgentImageSourceScripterExamples >> toolbarUpdatesAStoppedCopy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-10.4 a stopped copy offers Refresh image and Update image in its tool; Update copies the installation again and starts the image'>
	| aWorkbench aWorkSession aScripter aHeader |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := GtLWorkbenchAgentImageSourceExamples new
			stoppedCopyIn: aWorkbench.
	aScripter := self scripterExamples toolOn: aWorkSession.
	aHeader := self scripterExamples headerIn: aScripter.
	self
		assert: aHeader toolbarIds asArray
		equals: #(#startAndContinue #startImage).
	self
		assert: aHeader lifecycleIds asArray
		equals: #(#startAndContinue #startImage #refreshImage #updateImage #changeCodePolicy #delete #deleteWithAgentFolder).
	self scripterExamples clickLifecycleAction: #updateImage in: aScripter.
	self
		assert: aWorkSession submissions lastOperation kindKey
		equals: #updateImage.
	self assert: aWorkSession submissions lastOperation isDone.
	self
		assert: (aWorkSession installation directory / 'GlamorousToolkit.changes') contents
		equals: 'changes of the source image, updated'.
	self assert: aWorkSession status state equals: GtLWorkSessionState running.
	self assert: (aHeader lifecycleIds includes: #stopImage).
	self scripterExamples assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]
