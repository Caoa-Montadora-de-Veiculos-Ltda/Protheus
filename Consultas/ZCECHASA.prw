#Include 'protheus.ch'
#Include 'totvs.ch'
#Include "FWMVCDEF.ch"

//Static __CHASSI As Character

/*/{Protheus.doc} User Function ZCECHASA
(Função responasvel pela Consulta Padrão ZZRCHA)
@type     Function
@author   DAC Denilso
@since    18/07/25
@version  P12
@param    param_name, param_type, param_descr
@return   return_var, return_type, return_description
@example
(examples)
@see (https://centraldeatendimento.totvs.com/hc/pt-br/articles/360027506172-Cross-Segmento-TOTVS-Backoffice-Linha-Protheus-ADVPL-Consulta-especifica-com-retorno-em-vari%C3%A1vel)
/*/
Function U_ZCECHASA(_cCodProd, _cFabMod)
Local _aRet      	:= {}                                                       aS ARRAY
Local cGetChassi   	:= Space(TAMSX3("VV1_CHASSI")[1])                           As CHARACTER
Local cGetFabMod   	:= Space(TAMSX3("VV1_FABMOD")[1])                           As CHARACTER
Local _cDescriSay  	:= 'Consulta Chassi Veiculo'                                As CHARACTER
Local _oTGetChassi                                                              As CHARACTER
Local _oTGetFabMod                                                              As CHARACTER

Local _nlin1                                                                    As NUMERIC
Local _ncol1                                                                    As NUMERIC
Local _nlin2                                                                    As NUMERIC
Local _ncol2                                                                    As NUMERIC
Local _nLin3                                                                    As NUMERIC
Local _nCol3                                                                    As NUMERIC
Local _nLin4                                                                    As NUMERIC
Local _nCol4                                                                    As NUMERIC

Local _lHasButton  	:= .T.                                                      As LOGICAL
Local _lRet      	:= .F.                                                      As LOGICAL

Local _oDlg                                                                     As OBJECT
Local _oSay                                                                     As OBJECT

Local _bProcessa  	:= {||FWMsgRun(, {|_oSay| fMontaArray(_oSay, _cCodProd, cGetChassi, cGetFabMod) }, _cDescriSay, "Carregando dados...")}     As CODEBLOCK

Default _cCodProd 	:= ""
Default _cFabMod    := ""

Private _oLbx
Private _aCpos    	:= {}
Private _cRet      	:= ''
 
	SB1->(DbSetOrder(1))
	SB1->(DbSeek(FWxFilial("SB1")+_cCodProd))
    FWMsgRun(, {|_oSay| fMontaArray(_oSay, _cCodProd, , _cFabMod) }, _cDescriSay, "Aguarde carregando dados "+SB1->B1_DESC+"...")
 
    DEFINE MSDIALOG _oDlg TITLE "Consulta Chassi Veiculo "+SB1->B1_DESC FROM 0,0 TO 320,700 PIXEL
    _nlin1 := 001
    _ncol1 := 10
    _nlin2 := 20
    _ncol2 := 10

    _nLin3 := 200
    _nCol3 := 010
    _nLin4 := 200
    _nCol4 := 010


    _oTGetChassi := TGet():New( _nlin1, _ncol1,{ | u | If( PCount() == 0, cGetChassi, cGetChassi := u ) },_oDlg, _nLin3, _nCol3, "@!",, 0,         ,,.F.,,.T.,,.F.,,.F.,.F.,_bProcessa,.F.,.F.,,/*24*/,,,,_lHasButton/*28*/,,,'Chassi        ' /*cLabelText*/,,,,/*cPlaceHold*/)
    _oTGetFabMod := TGet():New( _nlin2, _ncol2,{ | u | If( PCount() == 0, cGetFabMod, cGetFabMod := u ) },_oDlg, _nLin4, _nCol3, "@!",, 0, 16777215,,.F.,,.T.,,.F.,,.F.,.F.,_bProcessa,.F.,.F.,,      ,,,,_lHasButton      ,,,'Fab/Mod     '   /*cLabelText*/,,,,/*cPlaceHold*/)
 
    //_oTGetChassi := TGet():New( 001, 010,{ | u | If( PCount() == 0, cGetChassi, cGetChassi := u ) },_oDlg,317, 009, "@!",, 0,         ,,.F.,,.T.,,.F.,,.F.,.F.,_bProcessa,.F.,.F.,,/*24*/,,,,_lHasButton/*28*/,,,'Chassi' /*cLabelText*/,,,,/*cPlaceHold*/)
    //_oTGetFabMod := TGet():New( 015, 010,{ | u | If( PCount() == 0, cGetFabMod, cGetFabMod := u ) },_oDlg,317, 009, "@!",, 0, 16777215,,.F.,,.T.,,.F.,,.F.,.F.,_bProcessa,.F.,.F.,,      ,,,,_lHasButton      ,,,'Fab/Mod'/*cLabelText*/,,,,/*cPlaceHold*/)
    @ 050,010 LISTBOX _oLbx FIELDS HEADER 'Chassi','Ano Fabr/Mod'  SIZE 335,95 OF _oDlg PIXEL
 
    _oLbx:SetArray( _aCpos )
    _oLbx:bLine      := {|| _aCpos[_oLbx:nAt]}
    _oLbx:bLDblClick := {|| {_oDlg:End(), _lRet:=.T.,_aRet := _oLbx:aArray[_oLbx:nAt]} }
 
    //oTBtn1 := TButton():New( 148, 260, "Visualizar",_oDlg,{||FwMsgRun(Nil,{ |_oSay| fVisualiza(_oSay,_oLbx:aArray[_oLbx:nAt]) }, _cDescriSay, 'Aguarde carregando dados...')}, 40,10,,,.F.,.T.,.F.,,.F.,,,.F. )
    oTBtn1 := TButton():New( 148, 230, "Sair"       ,_oDlg,{|| _oDlg:End(), _lRet:=.F., _aRet := _oLbx:aArray[_oLbx:nAt] }, 040, 010,,,.F.,.T.,.F.,,.F.,,,.F. )
    oTBtn2 := TButton():New( 148, 290, "Selecionar" ,_oDlg,{|| _oDlg:End(), _lRet:=.T., _aRet := _oLbx:aArray[_oLbx:nAt] }, 040, 010,,,.F.,.T.,.F.,,.F.,,,.F. )
  
    ACTIVATE MSDIALOG _oDlg CENTER
 
    If Len(_aRet) > 0 .And. _lRet
        If Empty(_aRet[1])
            _lRet := .F.
        Else
            DBSelectArea('VV1')

            VV1->(DbGoto(_aRet[3]))

            //__CHASSI := VV1->VV1_CHASSI
            _lRet := .T.
        EndIf
    EndIf
Return _lRet
 
/*/{Protheus.doc} User Function ZCECHASR
(Retorna o resultado da pesquisa)
@author   DAC Denilso
@since    18/07/25
@version  P12
@param    param_name, param_type, param_descr
@return   return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
    /*/
//Function U_ZCECHASR()
//Return __CHASSI
 
/*/{Protheus.doc} FVisualiza
(Função responsavel pela visualização do cadastro  posicionado no grid)
@type  Static Function
@author   DAC Denilso
@since    18/07/25
@version  P12
@param    param_name, param_type, param_descr
@return   return_var, return_type, return_description
@example
(examples)
@see (https://tdn.totvs.com/display/framework/FWExecView)
/*/
Static Function FVisualiza(_oSay,_aForn)
     //Posiciona para visualização
    IF Len(_aForn) > 0
        DBSelectArea('VV1')
        VV1->(DBSetOrder(2))	//VV1_FILIAL+VV1_CHASSI  
        VV1->(DBSeek(FwXFilial('VV1')+_aForn[1]))
    EndIF
    _oSay:SetText("Carregando dados Veiculo "+SB1->B1_DESC+" Chassi "+VV1->VV1_CHASSI)
    lOk := ( FWExecView('Visualização Dados do Veiculo','CRMA980' /*LOCALIZAR ID CORRETO*/ , MODEL_OPERATION_VIEW,,    { || .T. } ) == 0 )
Return Nil
 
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
Static Function fMontaArray(_oSay, _cCodProd, cGetChassi, cGetFabMod)
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _cGrupo		:= AllTrim(SuperGetMv('CAOA_NFR08',.F.,"VEIA"))	        As CHARACTER
Local _cWhereVV1    := ""                                                   As CHARACTER
Local _cCond 																As CHARACTER

Default _cChassi 	:= ""
Default cGetChassi  := ""
Default cGetFabMod  := ""

    _aCpos  := {}
	_cCond  := FormatIn(_cGrupo,";")
	_cCond  := "%"+_cCond+"%"

    If !Empty(cGetChassi)
        _cWhereVV1 += If(Empty(_cWhereVV1),"AND","") + " VV1.VV1_CHASSI = '"+AllTrim(cGetChassi)+"' "
    Endif    
    If !Empty(cGetFabMod)
        _cWhereVV1 += If(Empty(_cWhereVV1),"AND","") + " VV1.VV1_FABMOD = '"+AllTrim(cGetFabMod)+"' "
    Endif    
    _cWhereVV1 := "%"+_cWhereVV1+"%"
    _cTime      := left(time(), 2) + substr(time(), 4, 2)

	// VV1->(DBSetOrder(10))  //VV1_FILIAL+VV1_CODMAR+VV1_MODVEI+VV1_SEGMOD                                                                                                                     
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT VV1.VV1_CHASSI
				, VV1.VV1_FABMOD
				, ISNULL( VV1.R_E_C_N_O_, 0)  AS  NREGVV1
		FROM %Table:VV1% VV1
        JOIN %Table:VB0% VB0
            ON  VB0.%notDel%
            AND VB0.VB0_FILIAL 	= %xFilial:VB0%
            AND VB0.VB0_CHAINT  = VV1.VV1_CHAINT
            AND VB0.VB0_DATDES  = ' '
            AND VB0.VB0_DATBLO <> ' ' 
            AND (   VB0_DATVAL  > %Exp:DtoS(dDataBase)%
                    OR (VB0_DATVAL  = %Exp:DtoS(dDataBase)% AND VB0_HORVAL < %Exp:_cTime% ))
        JOIN %Table:SBF% SBF
            ON  SBF.%notDel%
            AND SBF.BF_FILIAL 	= %xFilial:SBF%
            AND SBF.BF_NUMSERI  = VV1.VV1_CHASSI
            AND (SBF.BF_QUANT - SBF.BF_EMPENHO) > 0 
        WHERE VV1.%notDel%
            AND VV1.VV1_FILIAL 	= %xFilial:VV1%
            AND VV1.VV1_SITVEI  = '0'
            %Exp:_cWhereVV1%								
            ORDER BY  1			
	EndSql
            //AND TRIM(VV1_MODVEI) | | TRIM(VV1_SEGMOD) = (  SELECT TRIM(B1_COD)  
            //VV1->VV1_BLQPRO := "0"  = Veiculo NAO BLOQUEADO para Listas de Prospeccao
            //AND VB0.VB0_DATDES  = ' '
            //AND VB0.VB0_DATBLO
            //AND (   VB0_DATVAL  > %Exp:DtoS(dDataBase)%
            //    OR (VB0_DATVAL  = %Exp:DtoS(dDataBase)% AND VB0_HORVAL < %Exp:_cTime% ))

    If (_cAliasPesq)->(!EOF()) 
   		While (_cAliasPesq)->(!Eof())
      		Aadd( _aCpos,{	(_cAliasPesq)->VV1_CHASSI,;
							(_cAliasPesq)->VV1_FABMOD,;
                            (_cAliasPesq)->NREGVV1;
                         })   
      		(_cAliasPesq)->(dbSkip())
   		EnddO 
	Endif
 
    If Len(_aCpos) == 0
        aAdd(_aCpos,{" "," "})
    EndIf

    IF ValType(_oLbx) == 'O'
        _oLbx:SetArray( _aCpos )
        _oLbx:bLine     := {|| _aCpos[_oLbx:nAt]}
        _oLbx:nAt 		:= 1
        _oLbx:refresh()
    EndIF
Return Nil


/*
            AND CONCAT(TRIM(VV1_MODVEI), TRIM(VV1_SEGMOD)) = (  SELECT TRIM(B1_COD)  
										                FROM SB1010 SB1
										                WHERE SB1.%notDel% 
                                                            AND SB1.B1_FILIAL 	= %xFilial:SB1% 	
										                    AND TRIM(B1_COD)	= %Exp:AllTrim(_cCodProd)%   	
										                    AND B1_GRUPO 		IN %Exp:_cCond% 	
										                    AND B1_MSBLQL		<> '1' )   

*/
