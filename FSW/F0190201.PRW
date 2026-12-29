#Include "Totvs.ch"

/*/{Protheus.doc} F0190201
    Rotina para abertura de tela com dados bancarios caso o tipo for RA.
@type function
@version 1.0
@author FSW - TOTVS
@since 24/10/2026
@return Caractere, cTipoReg - Retorna o tipo do registro
/*/
User Function F0190201()
    Local cTipoReg  As Character
    Local aArea     As Array

    //Atribuindo valor na variável
    aArea       := FWGetArea()    
    cTipoReg    := Posicione('P29',1,xFilial('P29')+M->E1_XDEPTO+M->E1_XFINAL,'P29_TIPO')

    If cTipoReg == "RA "
        M->E1_TIPO := "RA "
        // E chama a função nativa que abre a tela de dados bancários do Contas a Receber
        If FindFunction("FA040Tipo")
            FA040Tipo() // Função nativa que valida o tipo e aciona as telas acessórias
        EndIf    
    EndIf    

    FWRestArea(aArea)

Return cTipoReg

/*/{Protheus.doc} F0190301
    Rotina para abertura de tela com dados bancarios caso o tipo for PA.
@type function
@version 1.0
@author FSW - TOTVS
@since 27/10/2026
@return Caractere, cTipoReg - Retorna o tipo do registro
/*/
User Function F0190301()
    Local cTipoReg  As Character
    Local aArea     As Array

    //Atribuindo valor na variável
    aArea       := FWGetArea() 
    cTipoReg := Posicione('P76',1,xFilial('P76') + M->E2_XDEPTO + M->E2_XFINAL,'P76_TIPO')

    If Alltrim(cTipoReg) == "PA"
        M->E2_TIPO := "PA "
        // E chama a função nativa que abre a tela de dados bancários do Contas a Receber
        If FindFunction("FA050Tipo")
            FA050Tipo() // Função nativa que valida o tipo e aciona as telas acessórias
        EndIf    
    EndIf       

    FWRestArea(aArea)

Return cTipoReg
