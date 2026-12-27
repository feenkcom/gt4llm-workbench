"
I am GT's rule on class comments ({{gtClass:GtClassWithCommentsContainingMissingReferences}}) for the packages of the workbench's repository.

GT's architectural report does not analyse these packages.

Every class, method, example, package and pragma that a class comment of these packages links to must exist; {{gtClass:GtLWorkbenchClassCommentAnnotations}} checks that the annotations are valid. My {{gtMethod:GtLWorkbenchClassCommentReferences>>#packagesToAnalyse}} are the packages the workbench's baseline lists, the example client's included, and the baseline's own package; a listed package that is not loaded is an error that names it, so the rule never passes by reading fewer packages. I keep GT's rule and its views of the missing references, and change only which packages it reads. {{gtMethod:GtLWorkbenchRepositoryExamples>>#classCommentsLinkToExistingCode}} runs me.
"
Class {
	#name : 'GtLWorkbenchClassCommentReferences',
	#superclass : 'GtClassWithCommentsContainingMissingReferences',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLWorkbenchClassCommentReferences >> packageNamesToAnalyse [
	^ (GtLWorkbenchPackages baselinePackageSpecs collect: [ :each | each name ])
		, {GtLWorkbenchPackages baselineName}
]

{ #category : 'accessing' }
GtLWorkbenchClassCommentReferences >> packagesToAnalyse [
	"The packages of the workbench's repository: those its baseline lists, the example client's too, and the baseline's own. A listed package that is not loaded is an error that names it, never a package left out."

	| theNames theMissing |
	theNames := self packageNamesToAnalyse.
	theMissing := theNames
			reject: [ :each | self packageOrganizer includesPackageNamed: each ].
	theMissing
		ifNotEmpty: [ self
				error: 'the workbench baseline lists packages that are not loaded: '
						, (', ' join: theMissing) ].
	^ theNames collect: [ :each | self packageOrganizer packageNamed: each ]
]
