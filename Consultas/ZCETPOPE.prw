#Include 'protheus.ch'
#Include 'totvs.ch'
#Include "FWMVCDEF.ch"

Static cTPO_CODIGO As CHARACTER
/*/{Protheus.doc} User Function ZCECHASA
(Função responasvel pela Consulta Padrão ZCETPOPE Consulta de operação amarrada a Motivo Solicitação Remessa)
@type     Function
@author   DAC Denilso
@since    23/07/25
@version  P12
@param    param_name, param_type, param_descr
@return   return_var, return_type, return_description
@example
(examples)
@see (https://centraldeatendimento.totvs.com/hc/pt-br/articles/360027506172-Cross-Segmento-TOTVS-Backoffice-Linha-Protheus-ADVPL-Consulta-especifica-com-retorno-em-vari%C3%A1vel)
/*/
Function U_ZCETPOPE( _cMotivo, _cOper  )
Local _aRet          := {}                                                       AS ARRAY
Local _cGetOper       := Space(TAMSX3("ZZR_OPER")[1])                             As CHARACTER
Local _cDescriSay      := 'Consulta tipo de operação'                              As CHARACTER
Local _oTGetOper                                                                As CHARACTER
Local _cChaveMotivo    := AllTrim(SuperGetMv('CAOA_NFR11',.F.,"SR"))            As CHARACTER

Local _nlin1                                                                    As NUMERIC
Local _ncol1                                                                    As NUMERIC
Local _nlin2                                                                    As NUMERIC
Local _ncol2                                                                    As NUMERIC
Local _nLin3                                                                    As NUMERIC
Local _nCol3                                                                    As NUMERIC
Local _nLin4                                                                    As NUMERIC
Local _nCol4                                                                    As NUMERIC

Local _lHasButton      := .T.                                                      As LOGICAL
Local _lRet          := .F.                                                      As LOGICAL

Local _oDlg                                                                     As OBJECT
Local _oSay                                                                     As OBJECT
Local aSX5Data      := {}                                                       As ARRAY
Local cDescSX5      := ""                                                       As CHARACTER

Local _bProcessa      := {||FWMsgRun(, {|_oSay| fMontaArray(_oSay, _cMotivo, _cGetOper) }, _cDescriSay, "Carregando dados...")}     As CODEBLOCK

Default _cMotivo     := ""
Default _cOper      := ""

Private _oLbx
Private _aCpos        := {}
Private _cRet          := ''
Private _cRetTOper  := "  "

    FWMsgRun(, {|_oSay| fMontaArray(_oSay, _cMotivo, _cGetOper) }, _cDescriSay, "Aguarde carregando dados "+_cMotivo+"...")
    // Trecho descontinuado BSO MigCli
    // SX5->(MsSeek(FWxFilial("SX5") + _cChaveMotivo + _cMotivo))
    // DEFINE MSDIALOG _oDlg TITLE "Consulta Tipo de Operação referente ao Motivo "+_cMotivo+" - "+AllTrim(SX5->X5_DESCRI)  FROM 0,0 TO 320,700 PIXEL
    aSX5Data := FWGetSX5(_cChaveMotivo, _cMotivo)
    cDescSX5 := ""
    If !Empty(aSX5Data) .And. Len(aSX5Data) > 0
        cDescSX5 := aSX5Data[1][4]
    EndIf
    DEFINE MSDIALOG _oDlg TITLE "Consulta Tipo de Operação referente ao Motivo "+_cMotivo+" - "+AllTrim(cDescSX5)  FROM 0,0 TO 320,700 PIXEL
    _nlin1 := 001
    _ncol1 := 010
    _nlin2 := 020
    _ncol2 := 010

    _nLin3 := 200
    _nCol3 := 010
    _nLin4 := 200
    _nCol4 := 010

    _oTGetOper := TGet():New( _nlin1, _ncol1,{ | u | If( PCount() == 0, _cGetOper, _cGetOper := u ) },_oDlg, _nLin3, _nCol3, "@!",, 0,         ,,.F.,,.T.,,.F.,,.F.,.F.,_bProcessa,.F.,.F.,,/*24*/,,,,_lHasButton/*28*/,,,'Tp Operacao ' /*cLabelText*/,,,,/*cPlaceHold*/)

    @ 050,010 LISTBOX _oLbx FIELDS HEADER 'Motivo', 'Tp Operação', 'Descrição Operação'  SIZE 335,95 OF _oDlg PIXEL

    _oLbx:SetArray( _aCpos )
    _oLbx:bLine      := {|| _aCpos[_oLbx:nAt]}
    _oLbx:bLDblClick := {|| {_oDlg:End(), _lRet:=.T.,_aRet := _oLbx:aArray[_oLbx:nAt]} }

    oTBtn1 := TButton():New( 148, 230, "Sair"       ,_oDlg,{|| _oDlg:End(), _lRet:=.F., _aRet := _oLbx:aArray[_oLbx:nAt] }, 040, 010,,,.F.,.T.,.F.,,.F.,,,.F. )
    oTBtn2 := TButton():New( 148, 290, "Selecionar" ,_oDlg,{|| _oDlg:End(), _lRet:=.T., _aRet := _oLbx:aArray[_oLbx:nAt] }, 040, 010,,,.F.,.T.,.F.,,.F.,,,.F. )

    ACTIVATE MSDIALOG _oDlg CENTER

    cTPO_CODIGO := Space(TamSX3("C6_OPER")[1])
    If Len(_aRet) > 0 .And. _lRet
        If Empty(_aRet[1])
            _lRet := .F.
        Else
            // Trecho descontinuado BSO MigCli
            // DBSelectArea('SX5')
            // SX5->(DbGoto(_aRet[Len(_aRet)]))
            cTPO_CODIGO := _aRet[2]
            _lRet := .T.
        EndIf
    EndIf
Return _lRet

//--------------------------------------------------------
// RETORNA A VARIÁVEL ESTÁTICA PARA O CAMPO
//--------------------------------------------------------
Function U_ZCETPOPR()
Return (cTPO_CODIGO)

/*/{Protheus.doc} FMontaArray
(Retorna array com os dados)
@type  Static Function
@author   DAC Denilso
@since    18/07/25
@version  P12
@param    param_name, param_type, param_descr
@return   return_var, return_type, return_description
@example
(examples)
 @see (links_or_references)
/*/
Static Function fMontaArray( _oSay, _cMotivo, _cGetOper )
Local _cAliasPesq      := GetNextAlias()                                            As CHARACTER
Local _cChaveOper    := AllTrim(SuperGetMv('CAOA_NFR05',.F.,"DJ"))               As CHARACTER                                       
Local _cTabela        := AllTrim(SuperGetMv('CAOA_NFR13',.F.,"OM"))                As CHARACTER
Local _cWhere       := ""                                                       As CHARACTER
Local _aChave       := {}                                                       As ARRAY
Local _nPos                                                                     As NUMERIC
Local aSX5Data      := {}                                                       As ARRAY
Local cDescSX5      := ""                                                       As CHARACTER

Default _cMotivo     := ""
Default cGetTpOper  := ""

Begin Sequence

    //Se não estiver preenchido o motivo abortar
    If Empty(_cMotivo)
        aAdd(_aCpos,{" "," "," "," "})
        Break 
    Endif 
    _aCpos  := {}
    If !Empty(_cGetOper)
        _cWhere += " AND SX5.X5_DESCRI LIKE '%"+AllTrim(_cGetOper)+"%' "
    Endif    
    _cWhere := "%"+_cWhere+"%"

     BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        SELECT SX5.X5_CHAVE
                , SX5.X5_DESCRI
                , ISNULL( SX5.R_E_C_N_O_, 0)  AS  NREGSX5
                , TRIM(SX5.X5_CHAVE)    X5_CHAVE
                , TRIM(SX5.X5_DESCRI)   X5_DESCRI
        FROM %Table:SX5% SX5
        WHERE SX5.%notDel%
            AND SX5.X5_FILIAL         = %xFilial:SX5%
            AND SX5.X5_TABELA       = %Exp:_cTabela%
            AND SX5.X5_CHAVE        = %Exp:AllTrim(_cMotivo)% 
            AND SX5.X5_DESCRI       <> ' '
            %Exp:_cWhere%                                
            ORDER BY 2            
    EndSql
    If (_cAliasPesq)->(!EOF()) 
           While (_cAliasPesq)->(!Eof())
            _aChave  := StrTokArr2(AllTrim((_cAliasPesq)->X5_DESCRI),";")
            For _nPos := 1 To Len(_aChave)
                // Trecho descontinuado BSO MigCli
                // SX5->(MsSeek(FWxFilial("SX5") + _cChaveOper + _aChave[_nPos]))        //Tabela DJ é ref operação 
                // Aadd( _aCpos,{    (   _cAliasPesq)->X5_CHAVE,;
                //                     _aChave[_nPos],;
                //                     AllTrim(SX5->X5_DESCRI),;
                //                     (_cAliasPesq)->NREGSX5;
                //                 }) 
                aSX5Data := FWGetSX5(_cChaveOper, _aChave[_nPos])
                cDescSX5 := ""
                If !Empty(aSX5Data) .And. Len(aSX5Data) > 0
                    cDescSX5 := aSX5Data[1][4]
                EndIf
                Aadd( _aCpos,{    (   _cAliasPesq)->X5_CHAVE,;
                                    _aChave[_nPos],;
                                    AllTrim(cDescSX5),;
                                    (_cAliasPesq)->NREGSX5;
                                }) 
            Next               
              (_cAliasPesq)->(dbSkip())
           EnddO 
    Endif

    If Len(_aCpos) == 0
        aAdd(_aCpos,{" "," "," "})
    EndIf

    IF ValType(_oLbx) == 'O'
        _oLbx:SetArray( _aCpos )
        _oLbx:bLine     := {|| _aCpos[_oLbx:nAt]}
        _oLbx:nAt         := 1
        _oLbx:refresh()
    EndIF
End Sequence     
Return Nil

