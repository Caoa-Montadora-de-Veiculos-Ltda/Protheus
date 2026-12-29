#Include "TOTVS.ch"

/*/{Protheus.doc} F0120301
Função chamada para efetuar a gravação dos campos inclusão/alteração do contas a receber.
Chamada nos pontos de entrada: F040ALT e FA040FIN.

@type       User Function
@author     Rafael Riego
@since      31/07/2025
@project    CAOA
@param      lInclusao, logical, se é inclusão ou não
/*/
User Function F0120301(lInclusao As Logical)
    Local cAliasSE1 As character
    Local lLock     As Logical

    Default lInclusao := .F.

    If !(lLock := VerifLock("SE1", SE1->(RecNo())))
        RecLock("SE1", .F.)
    EndIf

    If lInclusao

        SE1->E1_XUSRINC := RetStamp()
        
        If IsInCallStack("FINA630") //[ACSJ - 08/12/2025 - CHAMADO 299] /// Efetivação de Solicitação de Transferência 

            cAliasSE1   := GetNextAlias()
            
            //nRecNoSe1 Variável Private [Posição do Título posicionado em tela]
            //Pesquisa em SQL para não perder o LOCK
            BeginSQL Alias cAliasSE1
                SELECT  E1_XEMP ,E1_XDIVIS  ,E1_XFIL    ,E1_XTPSAP  ,E1_XCODRAZ ,E1_XFORMA  ,E1_XNUMATR ,E1_XPLACA
                FROM    %table:SE1% SE1
                WHERE   SE1.R_E_C_N_O_ = %exp:nRecNoSe1%
                    AND SE1.%notdel%
            ENDSQL

            SE1->E1_XEMP    := (cAliasSE1)->E1_XEMP   
            SE1->E1_XDIVIS  := (cAliasSE1)->E1_XDIVIS     
            SE1->E1_XFIL    := (cAliasSE1)->E1_XFIL        
            SE1->E1_XTPSAP  := (cAliasSE1)->E1_XTPSAP     
            SE1->E1_XCODRAZ := (cAliasSE1)->E1_XCODRAZ    
            SE1->E1_XFORMA  := (cAliasSE1)->E1_XFORMA     
            SE1->E1_XNUMATR := (cAliasSE1)->E1_XNUMATR    
            SE1->E1_XPLACA  := (cAliasSE1)->E1_XPLACA     

            (cAliasSE1)->( dbCloseArea() )
            
        Endif   
        //---<FIM CHAMADO 299>

    Else
        SE1->E1_XUSRALT := RetStamp()
    EndIf

    If !lLock
        SE1->(MsUnlock())
    EndIf

Return Nil

/*/{Protheus.doc} F0120302
Função chamada para efetuar a gravação dos campos inclusão/alteração do contas a pagar.
Chamada nos pontos de entrada: F050ALT e FA050FIN.

@type       User Function
@author     Rafael Riego
@since      31/07/2025
@project    CAOA
@param      lInclusao, logical, se é inclusão ou não
/*/
User Function F0120302(lInclusao As Logical)

    Local lLock     As Logical

    Default lInclusao := .F.

    If !(lLock   := VerifLock("SE2", SE2->(RecNo())))
        RecLock("SE2", .F.)
    EndIf

    If lInclusao
        SE2->E2_XUSRINC := RetStamp()
    Else
        SE2->E2_XUSRALT := RetStamp()
    EndIf

    If !lLock
        SE2->(MsUnlock())
    EndIf

Return Nil

/*/{Protheus.doc} RetStamp
Retorna o stamp a ser gravado nos campos de usuário.

@type       Static Function
@author     Rafael Riego
@since      31/07/2025
@project    CAOA
@return     character, stamp contendo o formato: Nome - Data-Hora
/*/
Static Function RetStamp() As Character //mudar nome da função
Return Upper(AllTrim(UsrRetName(RetCodUsr()))) + " - " + FwTimeStamp(2)

/*/{Protheus.doc} VerifLock
Verifica se o recno do alias informado já está travado.

@type       Static Function
@author     Rafael Riego
@since      31/07/2025
@project    CAOA
@param      cAliasTab, character, alias da rotina: SE1 ou SE2
@param      nRecnoTit, numerical, recno que o lock será verificado
@return     logical, verdadeiro se o registro já está travado pela rotina
/*/
Static Function VerifLock(cAliasTab As Character, nRecnoTit As Numeric) As Logical

    Local aRecnos   As Array
    Local lLock     As Logical

    If cAliasTab == "SE1"
        aRecnos     := SE1->(DbRLockList())
        nRecnoTit   := IIf(nRecnoTit == Nil, SE1->(RecNo()), nRecnoTit)
    Else
        aRecnos     := SE2->(DbRLockList())
        nRecnoTit   := IIf(nRecnoTit == Nil, SE2->(RecNo()), nRecnoTit)
    EndIf

    lLock := ASCan(aRecnos, {|recno| recno == nRecnoTit}) > 0

    FwFreeArray(aRecnos)

Return lLock
