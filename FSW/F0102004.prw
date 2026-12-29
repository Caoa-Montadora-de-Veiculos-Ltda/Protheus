////////////////
/// Includes ///
////////////////

    #Include 'Protheus.ch'

///////////////
/// Statics ///
///////////////

    Static __dDtBor := CToD("")
    Static __cRef2  := Space(TamSx3("E2_XREFER2")[1])

/*/F0102004
Função que Salva os Dados para as variaveis
Author : Rodrigo Salomão
Since  : 14/10/2025
/*/
User Function F0102004(dDtBor,cRef2)

    __dDtBor := dDtBor
    __cRef2  := cRef2

Return

/*/F0102005
Função que Carrega os Dados das variaveis
Author : Rodrigo Salomão
Since  : 14/10/2025
/*/
User Function F0102005()
    Local aRet := {}

    ///Adiciona as Variaveis na resposta
    aAdd(aRet,__dDtBor)
    aAdd(aRet,__cRef2 )

Return aRet

/*/F0102006
Função que Limpa os Dados das variaveis
Author : Rodrigo Salomão
Since  : 14/10/2025
/*/
User Function F0102006(cVariaveis)
    
    Default cVariaveis := ""

    if ("__dDtBor" $ cVariaveis)
        __dDtBor := CToD("")
    Endif

    if ("__cRef2" $ cVariaveis)
        __cRef2  := Space(10)
    Endif

Return 
