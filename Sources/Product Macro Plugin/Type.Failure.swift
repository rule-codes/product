#if Macro
    import Type_Algebra_Syntax

    extension Type.Failure {
        /// `error` as the failure it is: the type algebra throws only `Type.Failure`, but its initializers and its
        /// `rethrows` functions declare no error type.
        init(converting error: any Swift.Error) {
            self = error as? Type.Failure ?? Type.Failure(String(describing: error))
        }
    }
#endif
