"
I am GT's rule on the annotations of class comments ({{gtClass:GtClassWithCommentsContainingInvalidAnnotations}}) for the packages of the workbench's repository, which GT's architectural report does not analyse.

No class comment of these packages may hold a malformed annotation or one left open, a link to a method that is not an example, or an example preview that its result does not have. I read the same packages as {{gtClass:GtLWorkbenchClassCommentReferences}}, and change nothing else of GT's rule. {{gtMethod:GtLWorkbenchRepositoryExamples>>#classCommentsHoldOnlyValidAnnotations}} runs me.
"
Class {
	#name : 'GtLWorkbenchClassCommentAnnotations',
	#superclass : 'GtClassWithCommentsContainingInvalidAnnotations',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLWorkbenchClassCommentAnnotations >> packagesToAnalyse [
	^ GtLWorkbenchClassCommentReferences new packagesToAnalyse
]
